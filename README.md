# Runners Hub

A Flutter running-gear store backed by a PHP/MySQL API. Runner registration and
login use database-backed accounts; the catalog, shopping bag, and orders are
served from MySQL.

## Run it

From the `runnershub` directory:

```bash
flutter pub get
flutter run
```

## Flow

```text
Runner Onboarding ──Continue──▶ Sign Up ──Create Account──▶ Home
   │                                                        │
   └──Log in──▶ Sign Up (login mode)                        ├──Gear──▶ Catalog
                                                            ├──Bag───▶ Checkout / Orders
                                                            └──Profile
```

The signed-in store uses a bottom navigation bar to switch between Home,
Gear, Bag, and Profile. Home shows weekly mileage and account connection
status; Gear opens the searchable catalog; Bag contains saved items, checkout,
and recent orders; Profile shows runner details and sign-out.

## Structure

```text
assets/products/             bundled Pexels running and gear photography
assets/backgrounds/          Nairobi running-event photo used on onboarding
backend/runners_hub_api/     PHP + MySQL API (auth, products, cart, checkout, health)
lib/
  main.dart                  app root; creates AppController and AppScope
  controllers/               shared app, onboarding, sign-up, gear, dashboard logic
  views/                     onboarding, account, store, and catalog screens
  configs/                   routes, theme, category and colorway styling
  models/                    GearItem, BagEntry, OrderRecord, UserProfile
  services/                  HTTP client for the PHP API
  widgets/                   reusable UI: cards, fields, buttons, quantity sheet
  utils/                     formatting and form validators
```

## App architecture

The app follows a lightweight MVC-style structure:

- **Views** (`lib/views/`) build the screens and collect user input.
- **Controllers** (`lib/controllers/`) coordinate screen actions. `AppController`
  is the shared controller for signed-in user data, gear, mileage, bag, and
  orders. Feature controllers handle onboarding arguments, authentication
  requests, catalog filtering and selection, and dashboard checkout.
- **Models** (`lib/models/`) represent the data used by the app.
- **Services** (`lib/services/`) send HTTP requests and decode PHP API responses.
- **Widgets** (`lib/widgets/`) are reusable presentation components.
- **Configs** (`lib/configs/`) hold routes and visual/category configuration.

`main.dart` creates one `AppController` and exposes it through `AppScope`.
Views call controllers in response to user actions; the shared controller
updates local state and synchronizes with the API service. When it notifies
listeners, dependent views rebuild with the updated data.

The backend is a separate PHP REST API. It validates requests, accesses MySQL,
and returns JSON; the Dart app communicates with it through `ApiService`.

## Connect to XAMPP

1. Start **Apache** and **MySQL** in XAMPP.
2. Copy the contents of `backend/runners_hub_api` into
   `/opt/lampp/htdocs/runners_hub_api`. Copy `db_connect.php.example` to
   `db_connect.php` in that directory and set the MySQL credentials.
3. For a fresh database, import `backend/runners_hub_api/schema.sql` in
   phpMyAdmin. It creates `RUNNERS_HUB`, tables for accounts, products, bags,
   and orders, and 35 colorway-specific catalog items.
4. For an existing database, import each not-yet-run migration once, in this
   order: `migration_remove_budget_targets.sql`, `migration_remove_admin.sql`,
   `migration_expand_catalog.sql`, and `migration_update_product_photos.sql`.
   Then import the updated `schema.sql` once to add any new catalog rows. These
   migrations delete old budget target data, remove the seeded admin
   account/role, and update product photos and medal-holder names.
5. On an Android emulator, use the app's default API URL
   (`http://10.0.2.2/runners_hub_api`):

   ```bash
   flutter run
   ```

6. On a physical phone or custom host, pass `API_BASE_URL`:

   ```bash
   flutter run --dart-define=API_BASE_URL=http://YOUR_PC_IP/runners_hub_api
   ```

7. Verify the API and database by opening
   `http://localhost/runners_hub_api/get_products.php` and
   `http://localhost/runners_hub_api/health.php` in a browser. The health check
   should return `"database":"connected"`.

If the products URL returns **404**, the PHP API folder is not in the web root
at the path the app requests. Ensure
`/opt/lampp/htdocs/runners_hub_api/get_products.php` exists. A folder named
`runners_hub_api` containing only `login.php` and `register.php` is a different API;
copy this project's `backend/runners_hub_api` files into the expected folder.

Catalog photos include user-provided product images and bundled Pexels
photography; the stock-photo source links are recorded in
`assets/pexels_sources.md`. Category galleries show the supplied photos, while
product images are illustrative and not a claim that the pictured item is the
exact SKU.

The onboarding background is a CC0 photo by Lebu Ayiga of the Standard
Chartered Marathon warm-up at Parklands Sports Club, Nairobi:
https://commons.wikimedia.org/wiki/File:Stanchart_Marathon_Warm-up_race_2_2025.jpg
