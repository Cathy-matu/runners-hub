<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    header('Allow: POST, OPTIONS');
    api_json_response(['error' => 'Use POST to authenticate.'], 405);
}

$input = $_POST;
$contentType = $_SERVER['CONTENT_TYPE'] ?? '';
if (stripos($contentType, 'application/json') !== false) {
    $decoded = json_decode(file_get_contents('php://input'), true);
    if (!is_array($decoded)) {
        api_json_response(['error' => 'Request body must be valid JSON.'], 400);
    }
    $input = $decoded;
}

function auth_decimal($value, float $min, float $max, string $label): float
{
    if (!is_numeric($value)) {
        api_json_response(['error' => $label . ' is outside the allowed range.'], 400);
    }
    $number = (float) $value;
    if (!is_finite($number) || $number < $min || $number > $max) {
        api_json_response(['error' => $label . ' is outside the allowed range.'], 400);
    }
    return $number;
}

function auth_issue_token(mysqli $database, int $userId, int $hours): string
{
    $token = bin2hex(random_bytes(32));
    $tokenHash = hash('sha256', $token);
    $statement = $database->prepare(
        'INSERT INTO api_tokens (token_hash, user_id, expires_at)
         VALUES (?, ?, DATE_ADD(CURRENT_TIMESTAMP, INTERVAL ? HOUR))'
    );
    $statement->bind_param('sii', $tokenHash, $userId, $hours);
    $statement->execute();

    return $token;
}

function auth_user_record(mysqli $database, int $id): array
{
    $statement = $database->prepare(
        'SELECT id, full_name, email, focus, shoe_size_eu, weekly_km
         FROM users WHERE id = ? LIMIT 1'
    );
    $statement->bind_param('i', $id);
    $statement->execute();
    $user = $statement->get_result()->fetch_assoc();
    if ($user === null) {
        throw new RuntimeException('Authenticated user was not found.');
    }

    return [
        'id' => (int) $user['id'],
        'full_name' => $user['full_name'],
        'email' => $user['email'],
        'focus' => $user['focus'],
        'shoe_size_eu' => (float) $user['shoe_size_eu'],
        'weekly_km' => (float) $user['weekly_km'],
    ];
}

try {
    $database = api_db();
    $action = $input['action'] ?? '';

    if ($action === 'register') {
        $name = trim((string) ($input['full_name'] ?? ''));
        $email = strtolower(trim((string) ($input['email'] ?? '')));
        $password = (string) ($input['password'] ?? '');
        if ($name === '' || strlen($name) > 100) {
            api_json_response(['error' => 'Enter a name of at most 100 characters.'], 400);
        }
        if (strlen($email) > 100 || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            api_json_response(['error' => 'Enter a valid email address.'], 400);
        }
        if (strlen($password) < 6) {
            api_json_response(['error' => 'Password must be at least 6 characters.'], 400);
        }

        $focus = $input['focus'] ?? 'daily';
        if (!is_string($focus) || !in_array($focus, ['race', 'daily', 'trail'], true)) {
            api_json_response(['error' => 'Choose a valid running focus.'], 400);
        }
        $shoeSizeEu = auth_decimal($input['shoe_size_eu'] ?? 42, 35, 49, 'Shoe size');
        $weeklyKm = auth_decimal($input['weekly_km'] ?? 30, 5, 250, 'Weekly distance');
        $passwordHash = password_hash($password, PASSWORD_DEFAULT);

        $statement = $database->prepare(
            'INSERT INTO users
                (full_name, email, password_hash, focus, shoe_size_eu,
                 weekly_km)
             VALUES (?, ?, ?, ?, ?, ?)'
        );
        $statement->bind_param(
            'ssssdd',
            $name,
            $email,
            $passwordHash,
            $focus,
            $shoeSizeEu,
            $weeklyKm
        );
        try {
            $statement->execute();
        } catch (mysqli_sql_exception $error) {
            if ((int) $error->getCode() === 1062) {
                api_json_response(['error' => 'An account with that email already exists.'], 409);
            }
            throw $error;
        }

        $userId = (int) $database->insert_id;
        $token = auth_issue_token($database, $userId, 24);
        api_json_response(
            ['token' => $token, 'user' => auth_user_record($database, $userId)],
            201
        );
    }

    if ($action === 'update_distance') {
        $userId = api_require_user($database);
        $weeklyKm = auth_decimal($input['weekly_km'] ?? null, 5, 250, 'Weekly distance');

        $statement = $database->prepare(
            'UPDATE users SET weekly_km = ? WHERE id = ?'
        );
        $statement->bind_param('di', $weeklyKm, $userId);
        $statement->execute();
        api_json_response(['user' => auth_user_record($database, $userId)]);
    }

    if ($action === 'login') {
        $email = strtolower(trim((string) ($input['email'] ?? '')));
        $password = (string) ($input['password'] ?? '');
        if ($email === '' || $password === '') {
            api_json_response(['error' => 'Enter your login and password.'], 400);
        }

        $statement = $database->prepare(
            'SELECT id, password_hash FROM users
             WHERE email = ? LIMIT 1'
        );
        $statement->bind_param('s', $email);
        $statement->execute();
        $account = $statement->get_result()->fetch_assoc();
        if ($account === null || !password_verify($password, $account['password_hash'])) {
            api_json_response(['error' => 'Invalid login or password.'], 401);
        }

        $user = auth_user_record($database, (int) $account['id']);
        $token = auth_issue_token($database, (int) $account['id'], 24);

        api_json_response(['token' => $token, 'user' => $user]);
    }

    api_json_response(['error' => 'Unknown authentication action.'], 400);
} catch (Throwable $error) {
    error_log((string) $error);
    api_json_response(['error' => 'Authentication request failed.'], 500);
}
