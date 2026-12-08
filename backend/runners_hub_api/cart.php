<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

function bag_date($value): string
{
    if (
        !is_string($value) ||
        !preg_match('/^(\d{4})-(\d{2})-(\d{2})$/', $value, $parts) ||
        !checkdate((int) $parts[2], (int) $parts[3], (int) $parts[1])
    ) {
        api_json_response(['error' => 'A valid YYYY-MM-DD date is required.'], 400);
    }

    return $value;
}

function bag_entries($entries, string $date): array
{
    if (!is_array($entries) || count($entries) > 200) {
        api_json_response(['error' => 'The shopping bag must contain at most 200 entries.'], 400);
    }

    $cleanEntries = [];
    foreach ($entries as $entry) {
        if (!is_array($entry) || !is_array($entry['gear'] ?? null)) {
            api_json_response(['error' => 'A shopping bag entry has an invalid shape.'], 400);
        }

        $productId = filter_var(
            $entry['gear']['id'] ?? null,
            FILTER_VALIDATE_INT
        );
        $quantity = filter_var($entry['quantity'] ?? null, FILTER_VALIDATE_INT);
        $selectedSize = trim((string) ($entry['selected_size'] ?? 'One Size'));
        $addedAt = $entry['added_at'] ?? null;
        if (
            $productId === false || $productId < 1 ||
            $quantity === false || $quantity < 1 || $quantity > 20 ||
            $selectedSize === '' || strlen($selectedSize) > 40 ||
            !is_string($addedAt) ||
            !preg_match(
                '/^\d{4}-\d{2}-\d{2}T(\d{2}:\d{2}:\d{2})(?:\.\d+)?$/',
                $addedAt,
                $timeParts
            ) ||
            substr($addedAt, 0, 10) !== $date
        ) {
            api_json_response(['error' => 'A shopping bag entry contains invalid values.'], 400);
        }

        $timestamp = DateTimeImmutable::createFromFormat(
            '!Y-m-d H:i:s',
            $date . ' ' . $timeParts[1]
        );
        $parseErrors = DateTimeImmutable::getLastErrors();
        if (
            $timestamp === false ||
            ($parseErrors !== false &&
                ($parseErrors['warning_count'] > 0 || $parseErrors['error_count'] > 0))
        ) {
            api_json_response(['error' => 'A shopping bag entry has an invalid time.'], 400);
        }

        $cleanEntries[] = [
            'product_id' => (int) $productId,
            'quantity' => (int) $quantity,
            'selected_size' => $selectedSize,
            'added_at' => $timestamp->format('Y-m-d H:i:s'),
        ];
    }

    return $cleanEntries;
}

$method = $_SERVER['REQUEST_METHOD'] ?? '';
if (!in_array($method, ['GET', 'PUT'], true)) {
    header('Allow: GET, PUT, OPTIONS');
    api_json_response(['error' => 'Use GET or PUT to access the shopping bag.'], 405);
}

$body = [];
if ($method === 'PUT') {
    $contentType = $_SERVER['CONTENT_TYPE'] ?? '';
    if (stripos($contentType, 'application/json') === false) {
        api_json_response(['error' => 'Shopping bag updates must use JSON.'], 415);
    }
    $decoded = json_decode(file_get_contents('php://input'), true);
    if (!is_array($decoded)) {
        api_json_response(['error' => 'Request body must be valid JSON.'], 400);
    }
    $body = $decoded;
}

$date = bag_date(
    $method === 'GET' ? ($_GET['date'] ?? null) : ($body['date'] ?? null)
);

try {
    $database = api_db();
    $userId = api_require_user($database);

    if ($method === 'GET') {
        $statement = $database->prepare(
            'SELECT cart_items.id AS bag_id, cart_items.added_at,
                    cart_items.quantity, cart_items.selected_size,
                    cart_items.calculated_subtotal,
                    products.id, products.name, products.category,
                    products.colorway, products.size_spec, products.image_url,
                    products.price_kes,
                    products.weight_grams, products.stock, products.rating
             FROM cart_items
             INNER JOIN products ON products.id = cart_items.product_id
             WHERE cart_items.user_id = ? AND DATE(cart_items.added_at) = ?
             ORDER BY cart_items.added_at DESC, cart_items.id DESC'
        );
        $statement->bind_param('is', $userId, $date);
        $statement->execute();
        $result = $statement->get_result();
        $entries = [];
        while ($row = $result->fetch_assoc()) {
            $entries[] = [
                'id' => 'bag_' . (int) $row['bag_id'],
                'gear' => api_product_record($row),
                'quantity' => (int) $row['quantity'],
                'selected_size' => $row['selected_size'],
                'added_at' => str_replace(' ', 'T', $row['added_at']),
                'calculated_subtotal' => (int) $row['calculated_subtotal'],
            ];
        }

        $dayStatement = $database->prepare(
            'SELECT user_id FROM cart_days
             WHERE user_id = ? AND bag_date = ? LIMIT 1'
        );
        $dayStatement->bind_param('is', $userId, $date);
        $dayStatement->execute();
        $exists = $dayStatement->get_result()->num_rows > 0 || count($entries) > 0;

        api_json_response([
            'date' => $date,
            'exists' => $exists,
            'entries' => $entries,
        ]);
    }

    $entries = bag_entries($body['entries'] ?? null, $date);
    $database->begin_transaction();

    $dayStatement = $database->prepare(
        'INSERT INTO cart_days (user_id, bag_date)
         VALUES (?, ?)
         ON DUPLICATE KEY UPDATE updated_at = CURRENT_TIMESTAMP'
    );
    $dayStatement->bind_param('is', $userId, $date);
    $dayStatement->execute();

    $deleteStatement = $database->prepare(
        'DELETE FROM cart_items WHERE user_id = ? AND DATE(added_at) = ?'
    );
    $deleteStatement->bind_param('is', $userId, $date);
    $deleteStatement->execute();

    $productStatement = $database->prepare(
        'SELECT price_kes FROM products WHERE id = ? LIMIT 1'
    );
    $insertStatement = $database->prepare(
        'INSERT INTO cart_items
            (user_id, product_id, added_at, quantity, selected_size, calculated_subtotal)
         VALUES (?, ?, ?, ?, ?, ?)'
    );

    foreach ($entries as $entry) {
        $productId = $entry['product_id'];
        $productStatement->bind_param('i', $productId);
        $productStatement->execute();
        $product = $productStatement->get_result()->fetch_assoc();
        if ($product === null) {
            $database->rollback();
            api_json_response(['error' => 'A gear item in your bag no longer exists.'], 400);
        }

        $quantity = $entry['quantity'];
        $subtotal = (int) $product['price_kes'] * $quantity;
        $addedAt = $entry['added_at'];
        $size = $entry['selected_size'];
        $insertStatement->bind_param(
            'iisisi',
            $userId,
            $productId,
            $addedAt,
            $quantity,
            $size,
            $subtotal
        );
        $insertStatement->execute();
    }

    $database->commit();
    api_json_response(['date' => $date, 'saved' => true]);
} catch (Throwable $error) {
    if (isset($database) && $database instanceof mysqli) {
        $database->rollback();
    }
    error_log((string) $error);
    api_json_response(['error' => 'Could not access the shopping bag.'], 500);
}
