<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

$method = $_SERVER['REQUEST_METHOD'] ?? '';
if (!in_array($method, ['GET', 'POST'], true)) {
    header('Allow: GET, POST, OPTIONS');
    api_json_response(['error' => 'Use GET to list orders or POST to checkout.'], 405);
}

try {
    $database = api_db();
    $userId = api_require_user($database);

    if ($method === 'GET') {
        $statement = $database->prepare(
            'SELECT id, order_number, item_count, total_kes, status, created_at
             FROM orders
             WHERE user_id = ?
             ORDER BY created_at DESC, id DESC
             LIMIT 25'
        );
        $statement->bind_param('i', $userId);
        $statement->execute();
        $result = $statement->get_result();
        $orders = [];
        while ($row = $result->fetch_assoc()) {
            $orders[] = [
                'id' => (int) $row['id'],
                'order_number' => $row['order_number'],
                'item_count' => (int) $row['item_count'],
                'total_kes' => (int) $row['total_kes'],
                'status' => $row['status'],
                'created_at' => str_replace(' ', 'T', $row['created_at']),
            ];
        }
        api_json_response($orders);
    }

    $contentType = $_SERVER['CONTENT_TYPE'] ?? '';
    $body = $_POST;
    if (stripos($contentType, 'application/json') !== false) {
        $decoded = json_decode(file_get_contents('php://input'), true);
        if (!is_array($decoded)) {
            api_json_response(['error' => 'Request body must be valid JSON.'], 400);
        }
        $body = $decoded;
    }

    $date = (string) ($body['date'] ?? date('Y-m-d'));
    if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $date)) {
        api_json_response(['error' => 'A valid YYYY-MM-DD date is required.'], 400);
    }

    $database->begin_transaction();

    $bagQuery = $database->prepare(
        'SELECT cart_items.product_id, cart_items.quantity, cart_items.selected_size,
                products.name, products.price_kes, products.stock
         FROM cart_items
         INNER JOIN products ON products.id = cart_items.product_id
         WHERE cart_items.user_id = ? AND DATE(cart_items.added_at) = ?
         FOR UPDATE'
    );
    $bagQuery->bind_param('is', $userId, $date);
    $bagQuery->execute();
    $rows = $bagQuery->get_result()->fetch_all(MYSQLI_ASSOC);

    if (count($rows) === 0) {
        $database->rollback();
        api_json_response(['error' => 'Your bag is empty.'], 400);
    }

    $totalKes = 0;
    $itemCount = 0;
    foreach ($rows as $row) {
        $qty = (int) $row['quantity'];
        $stock = (int) $row['stock'];
        if ($qty > $stock) {
            $database->rollback();
            api_json_response(
                ['error' => 'Insufficient stock for ' . $row['name'] . '.'],
                409
            );
        }
        $totalKes += ((int) $row['price_kes']) * $qty;
        $itemCount += $qty;
    }

    $orderNumber = 'RH-' . strtoupper(bin2hex(random_bytes(3)));
    $orderStmt = $database->prepare(
        'INSERT INTO orders (user_id, order_number, item_count, total_kes, status)
         VALUES (?, ?, ?, ?, \'Confirmed\')'
    );
    $orderStmt->bind_param('isii', $userId, $orderNumber, $itemCount, $totalKes);
    $orderStmt->execute();
    $orderId = (int) $database->insert_id;

    $itemStmt = $database->prepare(
        'INSERT INTO order_items
            (order_id, product_id, product_name, selected_size, quantity, unit_price_kes, line_total_kes)
         VALUES (?, ?, ?, ?, ?, ?, ?)'
    );
    $stockStmt = $database->prepare(
        'UPDATE products SET stock = stock - ? WHERE id = ?'
    );

    foreach ($rows as $row) {
        $productId = (int) $row['product_id'];
        $qty = (int) $row['quantity'];
        $unitPrice = (int) $row['price_kes'];
        $lineTotal = $unitPrice * $qty;
        $productName = $row['name'];
        $size = $row['selected_size'];

        $itemStmt->bind_param(
            'iissiii',
            $orderId,
            $productId,
            $productName,
            $size,
            $qty,
            $unitPrice,
            $lineTotal
        );
        $itemStmt->execute();

        $stockStmt->bind_param('ii', $qty, $productId);
        $stockStmt->execute();
    }

    $clearBag = $database->prepare(
        'DELETE FROM cart_items WHERE user_id = ? AND DATE(added_at) = ?'
    );
    $clearBag->bind_param('is', $userId, $date);
    $clearBag->execute();

    $createdQuery = $database->prepare(
        'SELECT id, order_number, item_count, total_kes, status, created_at
         FROM orders WHERE id = ? LIMIT 1'
    );
    $createdQuery->bind_param('i', $orderId);
    $createdQuery->execute();
    $order = $createdQuery->get_result()->fetch_assoc();

    $database->commit();

    api_json_response([
        'order' => [
            'id' => (int) $order['id'],
            'order_number' => $order['order_number'],
            'item_count' => (int) $order['item_count'],
            'total_kes' => (int) $order['total_kes'],
            'status' => $order['status'],
            'created_at' => str_replace(' ', 'T', $order['created_at']),
        ],
    ], 201);
} catch (Throwable $error) {
    if (isset($database) && $database instanceof mysqli) {
        $database->rollback();
    }
    error_log((string) $error);
    api_json_response(['error' => 'Checkout failed.'], 500);
}
