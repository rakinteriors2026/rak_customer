import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rak_customer/core/data/db/app_database.dart';
import 'package:sqlite3/sqlite3.dart';

/// Opens a database at schema version 5 (the last version before the media
/// columns and before token columns were removed) and upgrades it.
void main() {
  test('upgrades a v5 database without losing non-removed columns', () async {
    final raw = sqlite3.openInMemory();
    raw.execute('''
      CREATE TABLE accounts (
        id TEXT NOT NULL PRIMARY KEY,
        phone TEXT NOT NULL UNIQUE,
        display_name TEXT NOT NULL,
        has_projects INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    raw.execute('''
      CREATE TABLE categories (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        sort_index INTEGER NOT NULL
      )
    ''');
    raw.execute('''
      CREATE TABLE products (
        id TEXT NOT NULL PRIMARY KEY,
        category_id TEXT NOT NULL,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        sales_mode TEXT NOT NULL,
        price_minor INTEGER,
        currency TEXT NOT NULL DEFAULT 'INR',
        specs TEXT NOT NULL,
        image_hint TEXT NOT NULL,
        published INTEGER NOT NULL DEFAULT 1,
        sort_cursor TEXT NOT NULL
      )
    ''');
    raw.execute('''
      CREATE TABLE otp_challenges (
        id TEXT NOT NULL PRIMARY KEY,
        phone TEXT NOT NULL,
        purpose TEXT NOT NULL,
        code TEXT NOT NULL,
        expires_at INTEGER NOT NULL,
        resend_after INTEGER NOT NULL,
        consumed INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');
    raw.execute(
      "INSERT INTO otp_challenges (id, phone, purpose, code, expires_at, resend_after, consumed, created_at) "
      "VALUES ('ch_1', '+919876540001', 'login', '123456', 1700003600, 1700001800, 0, 1700000000)",
    );
    raw.execute('''
      CREATE TABLE auth_sessions (
        id TEXT NOT NULL PRIMARY KEY,
        account_id TEXT NOT NULL,
        access_token TEXT NOT NULL,
        refresh_token TEXT NOT NULL,
        expires_at INTEGER NOT NULL
      )
    ''');
    raw.execute(
      "INSERT INTO accounts (id, phone, display_name, has_projects, created_at) "
      "VALUES ('acc_projects', '+919876540001', 'Anjali Menon', 1, 0)",
    );
    raw.execute(
      "INSERT INTO categories (id, name, sort_index) VALUES ('cat_furniture', 'Furniture', 0)",
    );
    raw.execute(
      "INSERT INTO products (id, category_id, name, description, sales_mode, price_minor, currency, specs, image_hint, published, sort_cursor) "
      "VALUES ('prod_oak_table', 'cat_furniture', 'Oak dining table', 'Solid oak', 'fixed_price', 1850000, 'INR', 'W 220cm', 'table', 1, 'p1')",
    );
    raw.execute(
      "INSERT INTO auth_sessions (id, account_id, access_token, refresh_token, expires_at) "
      "VALUES ('sess_1', 'acc_projects', 'access-secret', 'refresh-secret', 1700000000)",
    );
    raw.execute('PRAGMA user_version = 5');

    final db = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final account = await (db.select(
      db.accounts,
    )..where((t) => t.id.equals('acc_projects'))).getSingle();
    expect(account.phone, '+919876540001');
    expect(account.displayName, 'Anjali Menon');

    final product = await (db.select(
      db.products,
    )..where((t) => t.id.equals('prod_oak_table'))).getSingle();
    expect(product.name, 'Oak dining table');
    expect(product.priceMinor, 1850000);

    final session = await (db.select(
      db.authSessions,
    )..where((t) => t.id.equals('sess_1'))).getSingle();
    expect(session.accountId, 'acc_projects');

    final dumped = await db.customSelect('SELECT * FROM auth_sessions').get();
    final values = dumped.single.data.values.map((value) => '$value').toList();
    expect(values, isNot(contains('access-secret')));
    expect(values, isNot(contains('refresh-secret')));

    final challenge = await (db.select(
      db.otpChallenges,
    )..where((t) => t.id.equals('ch_1'))).getSingle();
    expect(challenge.phone, '+919876540001');
    expect(challenge.purpose, 'login');
    final challengeDump = await db
        .customSelect('SELECT * FROM otp_challenges')
        .get();
    final challengeValues = challengeDump.single.data.values
        .map((value) => '$value')
        .toList();
    expect(challengeValues, isNot(contains('123456')));
    expect(db.schemaVersion, greaterThan(5));
  });
}
