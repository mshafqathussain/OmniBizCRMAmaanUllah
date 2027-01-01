import 'dart:convert';
import 'dart:math' as math;
import 'package:cryptography/cryptography.dart';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'omnibizcrm.db');

    _database = await openDatabase(
      path,
      version: 38,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        final batch = db.batch();

        batch.execute("""
          CREATE TABLE IF NOT EXISTS purchases (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            purchase_number TEXT NOT NULL UNIQUE,
            supplier_id INTEGER NOT NULL,
            supplier_name TEXT NOT NULL,
            purchase_date TEXT NOT NULL,
            subtotal REAL NOT NULL DEFAULT 0,
            total REAL NOT NULL DEFAULT 0,
            paid REAL NOT NULL DEFAULT 0,
            remaining REAL NOT NULL DEFAULT 0,
            reference_number TEXT,
            notes TEXT,
            FOREIGN KEY (supplier_id) REFERENCES suppliers(id)
          )
        """);
        batch.execute("""
          CREATE TABLE IF NOT EXISTS purchase_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            purchase_id INTEGER NOT NULL,
            product_id INTEGER NOT NULL,
            product_name TEXT NOT NULL,
            unit TEXT NOT NULL DEFAULT 'pcs',
            quantity REAL NOT NULL,
            price REAL NOT NULL,
            total REAL NOT NULL,
            FOREIGN KEY (purchase_id) REFERENCES purchases(id),
            FOREIGN KEY (product_id) REFERENCES products(id)
          )
        """);

        batch.execute('''
          CREATE TABLE customers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            mobile TEXT,
            whatsapp TEXT,
            cnic TEXT,
            address TEXT,
            email TEXT,
            business_name TEXT,
            additional_contact TEXT,
            opening_balance REAL NOT NULL DEFAULT 0,
            notes TEXT,
            created_at TEXT NOT NULL,
            birthday TEXT,
            udhaar_due_date TEXT,
            business_registration_number TEXT,
            ntn TEXT
          )
        ''');

        batch.execute('''
          CREATE TABLE products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            owner_id INTEGER,
            name TEXT NOT NULL,
            barcode TEXT,
            sku TEXT,
            category TEXT,
            brand TEXT,
            purchase_price REAL NOT NULL DEFAULT 0,
            sale_price REAL NOT NULL DEFAULT 0,
            wholesale_price REAL NOT NULL DEFAULT 0,
            mrp REAL NOT NULL DEFAULT 0,
            tax_percent REAL NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'Active',
            description TEXT,
            quantity REAL NOT NULL DEFAULT 0,
            min_stock REAL NOT NULL DEFAULT 0,
            unit TEXT NOT NULL DEFAULT 'pcs',
            image_path TEXT,
            created_at TEXT NOT NULL
          )
        ''');

        batch.execute('''
          CREATE TABLE product_categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            owner_id INTEGER,
            name TEXT NOT NULL COLLATE NOCASE,
            created_at TEXT NOT NULL,
            UNIQUE(owner_id, name)
          )
        ''');

        batch.execute('''
          CREATE TABLE measurement_units (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL COLLATE NOCASE UNIQUE,
            created_at TEXT NOT NULL
          )
        ''');

        for (final finalUnit in [
          'Kg',
          'Gram',
          'Litre',
          'ML',
          'Piece',
          'Packet',
          'Dozen',
          'Box',
          'Plate',
        ]) {
          batch.execute(
            'INSERT OR IGNORE INTO measurement_units (name, created_at) VALUES (?, ?)',
            [finalUnit, DateTime.now().toIso8601String()],
          );
        }

        batch.execute('''
          CREATE TABLE suppliers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            mobile TEXT,
            address TEXT,
            balance REAL NOT NULL DEFAULT 0,
            company_name TEXT,
            whatsapp TEXT,
            email TEXT,
            cnic_ntn TEXT,
            city TEXT,
            country TEXT,
            contact_person TEXT,
            supplier_category TEXT,
            credit_limit REAL NOT NULL DEFAULT 0,
            payment_terms TEXT,
            bank_name TEXT,
            bank_account TEXT,
            bank_iban TEXT,
            status TEXT NOT NULL DEFAULT 'Active',
            notes TEXT,
            photo_path TEXT,
            created_at TEXT NOT NULL,
            udhaar_due_date TEXT
          )
        ''');

        batch.execute('''
          CREATE TABLE sales (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            bill_number TEXT NOT NULL UNIQUE,
            customer_id INTEGER,
            sale_date TEXT NOT NULL,
            subtotal REAL NOT NULL DEFAULT 0,
            discount REAL NOT NULL DEFAULT 0,
            tax REAL NOT NULL DEFAULT 0,
            delivery_charge REAL NOT NULL DEFAULT 0,
            other_charges REAL NOT NULL DEFAULT 0,
            reference_number TEXT,
            notes TEXT,
            total REAL NOT NULL DEFAULT 0,
            paid REAL NOT NULL DEFAULT 0,
            remaining REAL NOT NULL DEFAULT 0,
            payment_status TEXT NOT NULL DEFAULT 'Unpaid',
            udhaar_due_date TEXT,
            FOREIGN KEY (customer_id) REFERENCES customers(id)
          )
        ''');

        batch.execute('''
          CREATE TABLE sale_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            sale_id INTEGER NOT NULL,
            product_id INTEGER,
            product_name TEXT NOT NULL,
            product_category TEXT,
            unit TEXT NOT NULL DEFAULT 'pcs',
            quantity REAL NOT NULL,
            price REAL NOT NULL,
            item_discount REAL NOT NULL DEFAULT 0,
            cost_price REAL NOT NULL DEFAULT 0,
            total REAL NOT NULL,
            FOREIGN KEY (sale_id) REFERENCES sales(id),
            FOREIGN KEY (product_id) REFERENCES products(id)
          )
        ''');

        batch.execute('''
          CREATE TABLE payments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            customer_id INTEGER,
            sale_id INTEGER,
            amount REAL NOT NULL,
            payment_type TEXT NOT NULL,
            payment_method TEXT,
            payment_date TEXT NOT NULL,
            note TEXT,
            payment_reference TEXT,
            payment_email TEXT,
            bank_name TEXT,
            FOREIGN KEY (customer_id) REFERENCES customers(id),
            FOREIGN KEY (sale_id) REFERENCES sales(id)
          )
        ''');

        batch.execute('''
          CREATE TABLE supplier_payments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            supplier_id INTEGER NOT NULL,
            amount REAL NOT NULL,
            payment_method TEXT NOT NULL,
            payment_date TEXT NOT NULL,
            reference_number TEXT,
            note TEXT,
            FOREIGN KEY (supplier_id) REFERENCES suppliers(id)
          )
        ''');

        batch.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            category TEXT NOT NULL,
            description TEXT,
            amount REAL NOT NULL,
            payment_method TEXT,
            expense_date TEXT NOT NULL,
            paid_to TEXT,
            reference_number TEXT
          )
        ''');

        batch.execute('''
          CREATE TABLE stock_movements (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            product_id INTEGER NOT NULL,
            movement_type TEXT NOT NULL,
            quantity REAL NOT NULL,
            note TEXT,
            movement_date TEXT NOT NULL,
            FOREIGN KEY (product_id) REFERENCES products(id)
          )
        ''');

        batch.execute('CREATE INDEX idx_sales_date ON sales(sale_date)');
        batch.execute(
          'CREATE INDEX idx_payments_customer ON payments(customer_id)',
        );
        batch.execute(
          'CREATE INDEX idx_expenses_date ON expenses(expense_date)',
        );

        batch.execute('''
          CREATE TABLE sale_returns (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            return_number TEXT NOT NULL UNIQUE,
            refund_id TEXT NOT NULL UNIQUE,
            sale_id INTEGER NOT NULL,
            customer_id INTEGER,
            return_date TEXT NOT NULL,
            total_amount REAL NOT NULL DEFAULT 0,
            refund_method TEXT NOT NULL,
            reason TEXT,
            status TEXT NOT NULL DEFAULT 'Pending',
            requester_id TEXT,
            processor_id TEXT,
            approver_id TEXT,
            FOREIGN KEY (sale_id) REFERENCES sales(id),
            FOREIGN KEY (customer_id) REFERENCES customers(id)
          )
        ''');

        batch.execute('''
          CREATE TABLE sale_return_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            return_id INTEGER NOT NULL,
            sale_item_id INTEGER NOT NULL,
            product_id INTEGER,
            product_name TEXT NOT NULL,
            sold_quantity REAL NOT NULL,
            previously_returned_quantity REAL NOT NULL DEFAULT 0,
            return_quantity REAL NOT NULL,
            unit_price REAL NOT NULL,
            item_condition TEXT NOT NULL,
            stock_restored INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (return_id) REFERENCES sale_returns(id),
            FOREIGN KEY (sale_item_id) REFERENCES sale_items(id),
            FOREIGN KEY (product_id) REFERENCES products(id)
          )
        ''');

        batch.execute('''
          CREATE TABLE refund_transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            refund_id TEXT NOT NULL UNIQUE,
            return_id INTEGER NOT NULL,
            sale_id INTEGER NOT NULL,
            amount REAL NOT NULL,
            method TEXT NOT NULL,
            reason TEXT,
            status TEXT NOT NULL DEFAULT 'Pending',
            created_at TEXT NOT NULL,
            completed_at TEXT,
            verified_by TEXT,
            payment_reference TEXT,
            FOREIGN KEY (return_id) REFERENCES sale_returns(id),
            FOREIGN KEY (sale_id) REFERENCES sales(id)
          )
        ''');

        batch.execute('''
          CREATE TABLE refund_audit (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            return_id INTEGER NOT NULL,
            refund_id TEXT NOT NULL,
            action TEXT NOT NULL,
            amount REAL NOT NULL DEFAULT 0,
            method TEXT,
            actor_id TEXT,
            event_time TEXT NOT NULL,
            notes TEXT,
            FOREIGN KEY (return_id) REFERENCES sale_returns(id)
          )
        ''');

        batch.execute('''
          CREATE TABLE damaged_stock (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            return_id INTEGER NOT NULL,
            return_item_id INTEGER NOT NULL UNIQUE,
            product_id INTEGER,
            product_name TEXT NOT NULL,
            quantity REAL NOT NULL,
            item_condition TEXT NOT NULL DEFAULT 'Damaged',
            recorded_at TEXT NOT NULL,
            notes TEXT,
            FOREIGN KEY (return_id) REFERENCES sale_returns(id),
            FOREIGN KEY (return_item_id) REFERENCES sale_return_items(id),
            FOREIGN KEY (product_id) REFERENCES products(id)
          )
        ''');

        batch.execute('''
          CREATE TABLE sale_return_drafts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            draft_number TEXT NOT NULL UNIQUE,
            invoice_number TEXT,
            form_data TEXT NOT NULL DEFAULT '{}',
            status TEXT NOT NULL DEFAULT 'Draft',
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        batch.execute(
          'CREATE INDEX idx_sale_returns_sale ON sale_returns(sale_id)',
        );
        batch.execute(
          'CREATE INDEX idx_refunds_status ON refund_transactions(status)',
        );

        batch.execute('''
          CREATE TABLE IF NOT EXISTS module_records (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            module_key TEXT NOT NULL,
            title TEXT NOT NULL,
            form_data TEXT NOT NULL DEFAULT '{}',
            amount REAL NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'Saved',
            record_date TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT
          )
        ''');

        batch.execute('''
          CREATE INDEX IF NOT EXISTS idx_module_records_key_date
          ON module_records(module_key, record_date)
        ''');

        batch.execute('''
          CREATE TABLE IF NOT EXISTS owner_accounts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            business_name TEXT NOT NULL,
            business_kind TEXT NOT NULL DEFAULT 'Shop',
            business_type TEXT NOT NULL,
            owner_name TEXT NOT NULL,
            email TEXT NOT NULL COLLATE NOCASE UNIQUE,
            mobile TEXT NOT NULL,
            address TEXT NOT NULL,
            password_salt TEXT NOT NULL,
            password_hash TEXT NOT NULL,
            owner_recovery_code_salt TEXT,
            owner_recovery_code_hash TEXT,
            status TEXT NOT NULL DEFAULT 'Active',
            created_at TEXT NOT NULL
          )
        ''');

        batch.execute('''
        CREATE TRIGGER IF NOT EXISTS trg_owner_mobile_unique_insert
        BEFORE INSERT ON owner_accounts
        WHEN EXISTS (
          SELECT 1 FROM owner_accounts
          WHERE LOWER(TRIM(mobile)) = LOWER(TRIM(NEW.mobile))
        )
        BEGIN
          SELECT RAISE(ABORT, 'owner_mobile_duplicate');
        END;
        ''');
        batch.execute('''
        CREATE TRIGGER IF NOT EXISTS trg_owner_mobile_unique_update
        BEFORE UPDATE OF mobile ON owner_accounts
        WHEN EXISTS (
          SELECT 1 FROM owner_accounts
          WHERE LOWER(TRIM(mobile)) = LOWER(TRIM(NEW.mobile))
            AND id <> OLD.id
        )
        BEGIN
          SELECT RAISE(ABORT, 'owner_mobile_duplicate');
        END;
        ''');

        await batch.commit(noResult: true);
        await _createCashDrawerTables(db);
        await _createStaffTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await _createStaffTables(db);

        if (oldVersion < 38) {
          final customerColumns =
              await db.rawQuery('PRAGMA table_info(customers)');
          final customerNames = customerColumns.map((c) => c['name']).toSet();

          if (!customerNames.contains('business_registration_number')) {
            await db.execute(
              'ALTER TABLE customers ADD COLUMN business_registration_number TEXT',
            );
          }
          if (!customerNames.contains('ntn')) {
            await db.execute(
              'ALTER TABLE customers ADD COLUMN ntn TEXT',
            );
          }

          final salesColumns = await db.rawQuery('PRAGMA table_info(sales)');
          final salesNames = salesColumns.map((c) => c['name']).toSet();

          if (!salesNames.contains('udhaar_due_date')) {
            await db.execute(
              'ALTER TABLE sales ADD COLUMN udhaar_due_date TEXT',
            );
          }
        }

        if (oldVersion < 34) {
          final productColumns =
              await db.rawQuery('PRAGMA table_info(products)');
          if (!productColumns.any((c) => c['name'] == 'owner_id')) {
            await db
                .execute('ALTER TABLE products ADD COLUMN owner_id INTEGER');
          }

          final categoryColumns = await db.rawQuery(
            'PRAGMA table_info(product_categories)',
          );
          if (!categoryColumns.any((c) => c['name'] == 'owner_id')) {
            await db.execute('''
              ALTER TABLE product_categories RENAME TO product_categories_old
            ''');
            await db.execute('''
              CREATE TABLE product_categories (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                owner_id INTEGER,
                name TEXT NOT NULL COLLATE NOCASE,
                created_at TEXT NOT NULL,
                UNIQUE(owner_id, name)
              )
            ''');
            await db.execute('''
              INSERT INTO product_categories (id, name, created_at)
              SELECT id, name, created_at FROM product_categories_old
            ''');
            await db.execute('DROP TABLE product_categories_old');
          }

          final owners = await db.rawQuery('SELECT id FROM owner_accounts');
          if (owners.length == 1) {
            final ownerId = owners.first['id'];
            await db.update(
              'products',
              {'owner_id': ownerId},
              where: 'owner_id IS NULL',
            );
            await db.update(
              'product_categories',
              {'owner_id': ownerId},
              where: 'owner_id IS NULL',
            );
          }

          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_products_owner_id ON products(owner_id)',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_product_categories_owner_id ON product_categories(owner_id)',
          );
        }
        if (oldVersion < 30) {
          await _createCashDrawerTables(db);
        }
        if (oldVersion < 29) {
          final customerColumns =
              await db.rawQuery('PRAGMA table_info(customers)');
          final customerNames = customerColumns.map((c) => c['name']).toSet();
          if (!customerNames.contains('udhaar_due_date')) {
            await db.execute(
                'ALTER TABLE customers ADD COLUMN udhaar_due_date TEXT');
          }
          final supplierColumns =
              await db.rawQuery('PRAGMA table_info(suppliers)');
          final supplierNames = supplierColumns.map((c) => c['name']).toSet();
          if (!supplierNames.contains('udhaar_due_date')) {
            await db.execute(
                'ALTER TABLE suppliers ADD COLUMN udhaar_due_date TEXT');
          }
        }

        if (oldVersion < 28) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS supplier_payments (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              supplier_id INTEGER NOT NULL,
              amount REAL NOT NULL,
              payment_method TEXT NOT NULL,
              payment_date TEXT NOT NULL,
              reference_number TEXT,
              note TEXT,
              FOREIGN KEY (supplier_id) REFERENCES suppliers(id)
            )
          ''');
          await db.execute('''
            INSERT INTO supplier_payments
              (supplier_id, amount, payment_method, payment_date, reference_number, note)
            SELECT supplier_id, paid, 'Historical Purchase Payment',
              purchase_date, reference_number, 'Migrated from existing purchase record'
            FROM purchases WHERE paid > 0
          ''');
          final customerColumns =
              await db.rawQuery('PRAGMA table_info(customers)');
          final customerNames = customerColumns.map((c) => c['name']).toSet();
          if (!customerNames.contains('birthday')) {
            await db.execute('ALTER TABLE customers ADD COLUMN birthday TEXT');
          }
        }

        if (oldVersion < 27) {
          final columns = await db.rawQuery('PRAGMA table_info(payments)');
          final names = columns.map((c) => c['name']).toSet();
          if (!names.contains('payment_reference')) {
            await db.execute(
                'ALTER TABLE payments ADD COLUMN payment_reference TEXT');
          }
          if (!names.contains('payment_email')) {
            await db
                .execute('ALTER TABLE payments ADD COLUMN payment_email TEXT');
          }
          if (!names.contains('bank_name')) {
            await db.execute('ALTER TABLE payments ADD COLUMN bank_name TEXT');
          }
        }

        if (oldVersion < 25) {
          await db.execute(
            'ALTER TABLE products ADD COLUMN mrp REAL NOT NULL DEFAULT 0',
          );
        }

        if (oldVersion < 22) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS owner_accounts (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              business_name TEXT NOT NULL,
              business_kind TEXT NOT NULL DEFAULT 'Shop',
              business_type TEXT NOT NULL,
              owner_name TEXT NOT NULL,
              email TEXT NOT NULL COLLATE NOCASE UNIQUE,
              mobile TEXT NOT NULL,
              address TEXT NOT NULL,
              password_salt TEXT NOT NULL,
              password_hash TEXT NOT NULL,
            owner_recovery_code_salt TEXT,
            owner_recovery_code_hash TEXT,
              status TEXT NOT NULL DEFAULT 'Active',
              created_at TEXT NOT NULL
            )
          ''');
        }

        if (oldVersion < 26) {
          final ownerColumns =
              await db.rawQuery('PRAGMA table_info(owner_accounts)');
          final hasBusinessKind = ownerColumns.any(
            (column) => column['name'] == 'business_kind',
          );
          if (!hasBusinessKind) {
            await db.execute(
              "ALTER TABLE owner_accounts ADD COLUMN business_kind TEXT NOT NULL DEFAULT 'Shop'",
            );
          }
        }

        if (oldVersion < 23) {
          final columns = await db.rawQuery(
            'PRAGMA table_info(owner_accounts)',
          );
          final columnNames =
              columns.map((column) => column['name'] as String).toSet();

          if (!columnNames.contains('owner_recovery_code_salt')) {
            await db.execute(
              'ALTER TABLE owner_accounts ADD COLUMN owner_recovery_code_salt TEXT',
            );
          }

          if (!columnNames.contains('owner_recovery_code_hash')) {
            await db.execute(
              'ALTER TABLE owner_accounts ADD COLUMN owner_recovery_code_hash TEXT',
            );
          }
        }

        if (oldVersion < 24) {
          await db.execute('''
            CREATE TRIGGER IF NOT EXISTS trg_owner_mobile_unique_insert
            BEFORE INSERT ON owner_accounts
            WHEN EXISTS (
              SELECT 1 FROM owner_accounts
              WHERE LOWER(TRIM(mobile)) = LOWER(TRIM(NEW.mobile))
            )
            BEGIN
              SELECT RAISE(ABORT, 'owner_mobile_duplicate');
            END
          ''');
          await db.execute('''
            CREATE TRIGGER IF NOT EXISTS trg_owner_mobile_unique_update
            BEFORE UPDATE OF mobile ON owner_accounts
            WHEN EXISTS (
              SELECT 1 FROM owner_accounts
              WHERE LOWER(TRIM(mobile)) = LOWER(TRIM(NEW.mobile))
                AND id <> OLD.id
            )
            BEGIN
              SELECT RAISE(ABORT, 'owner_mobile_duplicate');
            END
          ''');
        }

        if (oldVersion < 21) {
          await db.execute("""
            CREATE TABLE IF NOT EXISTS purchases (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              purchase_number TEXT NOT NULL UNIQUE,
              supplier_id INTEGER NOT NULL,
              supplier_name TEXT NOT NULL,
              purchase_date TEXT NOT NULL,
              subtotal REAL NOT NULL DEFAULT 0,
              total REAL NOT NULL DEFAULT 0,
              paid REAL NOT NULL DEFAULT 0,
              remaining REAL NOT NULL DEFAULT 0,
              reference_number TEXT,
              notes TEXT,
              FOREIGN KEY (supplier_id) REFERENCES suppliers(id)
            )
          """);
          await db.execute("""
            CREATE TABLE IF NOT EXISTS purchase_items (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              purchase_id INTEGER NOT NULL,
              product_id INTEGER NOT NULL,
              product_name TEXT NOT NULL,
              unit TEXT NOT NULL DEFAULT 'pcs',
              quantity REAL NOT NULL,
              price REAL NOT NULL,
              total REAL NOT NULL,
              FOREIGN KEY (purchase_id) REFERENCES purchases(id),
              FOREIGN KEY (product_id) REFERENCES products(id)
            )
          """);
        }

        if (oldVersion < 20) {
          await db.execute(
            'ALTER TABLE sales ADD COLUMN delivery_charge REAL NOT NULL DEFAULT 0',
          );
          await db.execute(
            'ALTER TABLE sales ADD COLUMN other_charges REAL NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 2) {
          await db.execute(
            "ALTER TABLE sale_items ADD COLUMN product_category TEXT",
          );
          await db.execute(
            "ALTER TABLE sale_items ADD COLUMN unit TEXT NOT NULL DEFAULT 'pcs'",
          );
          await db.execute('''
            UPDATE sale_items
            SET
              product_category = (
                SELECT category FROM products
                WHERE products.id = sale_items.product_id
              ),
              unit = COALESCE((
                SELECT unit FROM products
                WHERE products.id = sale_items.product_id
              ), 'pcs')
          ''');
        }

        if (oldVersion < 3) {
          await db.execute('ALTER TABLE products ADD COLUMN image_path TEXT');
        }

        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE product_categories (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL COLLATE NOCASE UNIQUE,
              created_at TEXT NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE measurement_units (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL COLLATE NOCASE UNIQUE,
              created_at TEXT NOT NULL
            )
          ''');

          await db.execute('''
            INSERT OR IGNORE INTO product_categories (name, created_at)
            SELECT DISTINCT TRIM(category), CURRENT_TIMESTAMP
            FROM products
            WHERE category IS NOT NULL AND TRIM(category) != ''
          ''');

          await db.execute('''
            INSERT OR IGNORE INTO measurement_units (name, created_at)
            SELECT DISTINCT TRIM(unit), CURRENT_TIMESTAMP
            FROM products
            WHERE unit IS NOT NULL AND TRIM(unit) != ''
          ''');

          for (final finalUnit in [
            'Kg',
            'Gram',
            'Litre',
            'ML',
            'Piece',
            'Packet',
            'Dozen',
            'Box',
            'Plate',
          ]) {
            await db.insert(
                'measurement_units',
                {
                  'name': finalUnit,
                  'created_at': DateTime.now().toIso8601String(),
                },
                conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }
        if (oldVersion < 5) {
          await db.execute(
            'ALTER TABLE sales ADD COLUMN tax REAL NOT NULL DEFAULT 0',
          );
          await db.execute(
            'ALTER TABLE sales ADD COLUMN reference_number TEXT',
          );
          await db.execute('ALTER TABLE sales ADD COLUMN notes TEXT');
        }
        if (oldVersion < 6) {
          await db.execute('ALTER TABLE customers ADD COLUMN whatsapp TEXT');
          await db.execute('ALTER TABLE customers ADD COLUMN cnic TEXT');
          await db.execute('ALTER TABLE customers ADD COLUMN email TEXT');
          await db.execute(
            'ALTER TABLE customers ADD COLUMN business_name TEXT',
          );
          await db.execute(
            'ALTER TABLE customers ADD COLUMN additional_contact TEXT',
          );
          await db.execute('ALTER TABLE customers ADD COLUMN notes TEXT');
        }

        if (oldVersion < 7) {
          await db.execute('''
            CREATE TABLE sale_returns (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              return_number TEXT NOT NULL UNIQUE,
              refund_id TEXT NOT NULL UNIQUE,
              sale_id INTEGER NOT NULL,
              customer_id INTEGER,
              return_date TEXT NOT NULL,
              total_amount REAL NOT NULL DEFAULT 0,
              refund_method TEXT NOT NULL,
              reason TEXT,
              status TEXT NOT NULL DEFAULT 'Pending',
              requester_id TEXT,
              processor_id TEXT,
              approver_id TEXT,
              FOREIGN KEY (sale_id) REFERENCES sales(id),
              FOREIGN KEY (customer_id) REFERENCES customers(id)
            )
          ''');

          await db.execute('''
            CREATE TABLE sale_return_items (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              return_id INTEGER NOT NULL,
              sale_item_id INTEGER NOT NULL,
              product_id INTEGER,
              product_name TEXT NOT NULL,
              sold_quantity REAL NOT NULL,
              previously_returned_quantity REAL NOT NULL DEFAULT 0,
              return_quantity REAL NOT NULL,
              unit_price REAL NOT NULL,
              item_condition TEXT NOT NULL,
              stock_restored INTEGER NOT NULL DEFAULT 0,
              FOREIGN KEY (return_id) REFERENCES sale_returns(id),
              FOREIGN KEY (sale_item_id) REFERENCES sale_items(id),
              FOREIGN KEY (product_id) REFERENCES products(id)
            )
          ''');

          await db.execute('''
            CREATE TABLE refund_transactions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              refund_id TEXT NOT NULL UNIQUE,
              return_id INTEGER NOT NULL,
              sale_id INTEGER NOT NULL,
              amount REAL NOT NULL,
              method TEXT NOT NULL,
              reason TEXT,
              status TEXT NOT NULL DEFAULT 'Pending',
              created_at TEXT NOT NULL,
              completed_at TEXT,
              verified_by TEXT,
              payment_reference TEXT,
              FOREIGN KEY (return_id) REFERENCES sale_returns(id),
              FOREIGN KEY (sale_id) REFERENCES sales(id)
            )
          ''');

          await db.execute('''
            CREATE TABLE refund_audit (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              return_id INTEGER NOT NULL,
              refund_id TEXT NOT NULL,
              action TEXT NOT NULL,
              amount REAL NOT NULL DEFAULT 0,
              method TEXT,
              actor_id TEXT,
              event_time TEXT NOT NULL,
              notes TEXT,
              FOREIGN KEY (return_id) REFERENCES sale_returns(id)
            )
          ''');

          await db.execute(
            'CREATE INDEX idx_sale_returns_sale ON sale_returns(sale_id)',
          );
          await db.execute(
            'CREATE INDEX idx_refunds_status ON refund_transactions(status)',
          );
        }

        if (oldVersion < 8) {
          await db.execute('''
            CREATE TABLE damaged_stock (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              return_id INTEGER NOT NULL,
              return_item_id INTEGER NOT NULL UNIQUE,
              product_id INTEGER,
              product_name TEXT NOT NULL,
              quantity REAL NOT NULL,
              recorded_at TEXT NOT NULL,
              notes TEXT,
              FOREIGN KEY (return_id) REFERENCES sale_returns(id),
              FOREIGN KEY (return_item_id) REFERENCES sale_return_items(id),
              FOREIGN KEY (product_id) REFERENCES products(id)
            )
          ''');
        }
        if (oldVersion < 9) {
          await db.execute('''
            CREATE TABLE sale_return_drafts (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              draft_number TEXT NOT NULL UNIQUE,
              invoice_number TEXT,
              form_data TEXT NOT NULL DEFAULT '{}',
              status TEXT NOT NULL DEFAULT 'Draft',
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
        }

        if (oldVersion < 10) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS module_records (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              module_key TEXT NOT NULL,
              title TEXT NOT NULL,
              form_data TEXT NOT NULL DEFAULT '{}',
              amount REAL NOT NULL DEFAULT 0,
              status TEXT NOT NULL DEFAULT 'Saved',
              record_date TEXT NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT
            )
          ''');

          await db.execute('''
            CREATE INDEX IF NOT EXISTS idx_module_records_key_date
            ON module_records(module_key, record_date)
          ''');
        }

        if (oldVersion < 11) {
          final supplierColumns = [
            'company_name TEXT',
            'whatsapp TEXT',
            'email TEXT',
            'cnic_ntn TEXT',
            'city TEXT',
            'country TEXT',
            'contact_person TEXT',
            'supplier_category TEXT',
            'credit_limit REAL NOT NULL DEFAULT 0',
            'payment_terms TEXT',
            'bank_name TEXT',
            'bank_account TEXT',
            'bank_iban TEXT',
            "status TEXT NOT NULL DEFAULT 'Active'",
            'notes TEXT',
            'photo_path TEXT',
          ];

          for (final column in supplierColumns) {
            await db.execute('ALTER TABLE suppliers ADD COLUMN $column');
          }
        }

        if (oldVersion < 12) {
          await db.execute('ALTER TABLE expenses ADD COLUMN paid_to TEXT');
          await db.execute(
            'ALTER TABLE expenses ADD COLUMN reference_number TEXT',
          );
        }

        if (oldVersion < 13) {
          await db.execute('ALTER TABLE expenses ADD COLUMN title TEXT');
        }

        if (oldVersion < 14) {
          await db.execute('ALTER TABLE products ADD COLUMN brand TEXT');
          await db.execute(
            'ALTER TABLE products ADD COLUMN tax_percent REAL NOT NULL DEFAULT 0',
          );
          await db.execute(
            "ALTER TABLE products ADD COLUMN status TEXT NOT NULL DEFAULT 'Active'",
          );
          await db.execute('ALTER TABLE products ADD COLUMN description TEXT');
        }

        if (oldVersion < 15) {
          await db.execute('ALTER TABLE products ADD COLUMN barcode TEXT');
        }

        if (oldVersion < 17) {
          await db.execute(
            "ALTER TABLE damaged_stock ADD COLUMN item_condition TEXT NOT NULL DEFAULT 'Damaged'",
          );
        }

        if (oldVersion < 18) {
          await db.execute(
            'ALTER TABLE products ADD COLUMN wholesale_price REAL NOT NULL DEFAULT 0',
          );
        }

        if (oldVersion < 19) {
          await db.execute(
            'ALTER TABLE sale_items ADD COLUMN item_discount REAL NOT NULL DEFAULT 0',
          );
        }

        if (oldVersion < 16) {
          await db
              .execute('ALTER TABLE expenses ADD COLUMN main_category TEXT');
          await db.execute(
              'ALTER TABLE expenses ADD COLUMN expense_type_category TEXT');
          await db.execute('ALTER TABLE expenses ADD COLUMN expense_type TEXT');
          await db.execute(
              "ALTER TABLE expenses ADD COLUMN payment_status TEXT NOT NULL DEFAULT 'Unpaid'");
          await db.execute(
              'ALTER TABLE expenses ADD COLUMN paid_amount REAL NOT NULL DEFAULT 0');
          await db.execute('ALTER TABLE expenses ADD COLUMN frequency TEXT');
          await db
              .execute('ALTER TABLE expenses ADD COLUMN attachment_path TEXT');
        }
      },
      onOpen: (db) async {
        final columns = await db.rawQuery('PRAGMA table_info(expenses)');
        final existing = columns.map((c) => c['name'].toString()).toSet();

        final repairs = <String, String>{
          'main_category': 'TEXT',
          'expense_type_category': 'TEXT',
          'expense_type': 'TEXT',
          'payment_status': "TEXT NOT NULL DEFAULT 'Unpaid'",
          'paid_amount': 'REAL NOT NULL DEFAULT 0',
          'frequency': 'TEXT',
          'attachment_path': 'TEXT',
        };

        for (final entry in repairs.entries) {
          if (!existing.contains(entry.key)) {
            await db.execute(
              'ALTER TABLE expenses ADD COLUMN ${entry.key} ${entry.value}',
            );
          }
        }
      },
    );

    return _database!;
  }

  Future<List<Map<String, dynamic>>> searchCustomers(String query) async {
    final db = await database;
    final q = query.trim();
    return db.query(
      'customers',
      where: q.isEmpty
          ? null
          : 'name LIKE ? OR mobile LIKE ? OR whatsapp LIKE ? OR CAST(id AS TEXT) LIKE ? OR business_registration_number LIKE ? OR ntn LIKE ?',
      whereArgs: q.isEmpty
          ? null
          : [
              '%$q%',
              '%$q%',
              '%$q%',
              '%$q%',
              '%$q%',
              '%$q%',
            ],
      orderBy: 'name COLLATE NOCASE ASC',
      limit: 30,
    );
  }

  Future<List<Map<String, dynamic>>> searchProducts(String query) async {
    final db = await database;
    final q = query.trim();
    return db.query(
      'products',
      where: q.isEmpty ? null : 'name LIKE ? OR sku LIKE ?',
      whereArgs: q.isEmpty ? null : ['%$q%', '%$q%'],
      orderBy: 'name COLLATE NOCASE ASC',
    );
  }

  Future<Map<String, dynamic>?> getProductById(int id) async {
    final db = await database;
    final rows = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, dynamic>?> getProductByBarcode(String barcode) async {
    final db = await database;
    final code = barcode.trim();
    if (code.isEmpty) return null;

    final rows = await db.query(
      'products',
      where: 'LOWER(TRIM(barcode)) = LOWER(?) OR LOWER(TRIM(sku)) = LOWER(?)',
      whereArgs: [code, code],
      limit: 1,
    );

    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await database;
    return db.query('product_categories', orderBy: 'name COLLATE NOCASE ASC');
  }

  Future<List<Map<String, dynamic>>> getMeasurementUnits() async {
    final db = await database;
    return db.query('measurement_units', orderBy: 'name COLLATE NOCASE ASC');
  }

  Future<Map<String, dynamic>?> getCustomerById(int id) async {
    final databaseInstance = await database;
    final rows = await databaseInstance.query(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> addCustomer({
    required String name,
    String? mobile,
    String? whatsapp,
    String? cnic,
    String? address,
    String? email,
    String? businessName,
    String? additionalContact,
    String? businessRegistrationNumber,
    String? ntn,
    double openingBalance = 0,
    String? notes,
    String? birthday,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError('Customer name is required');
    }
    if (!openingBalance.isFinite) {
      throw ArgumentError('Invalid opening balance');
    }
    final db = await database;
    return db.insert('customers', {
      'name': cleanName,
      'mobile': mobile?.trim(),
      'whatsapp': whatsapp?.trim(),
      'cnic': cnic?.trim(),
      'address': address?.trim(),
      'email': email?.trim(),
      'business_name': businessName?.trim(),
      'additional_contact': additionalContact?.trim(),
      'business_registration_number': businessRegistrationNumber?.trim(),
      'ntn': ntn?.trim(),
      'opening_balance': openingBalance,
      'notes': notes?.trim(),
      'birthday': birthday?.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getCustomers({String query = ''}) async {
    final db = await database;
    final q = query.trim();
    return db.query(
      'customers',
      where: q.isEmpty
          ? null
          : 'name LIKE ? OR mobile LIKE ? OR whatsapp LIKE ? OR email LIKE ? OR business_name LIKE ? OR business_registration_number LIKE ? OR ntn LIKE ?',
      whereArgs: q.isEmpty ? null : List.filled(7, '%$q%'),
      orderBy: 'name COLLATE NOCASE ASC',
    );
  }

  Future<int> updateCustomer({
    required int id,
    required String name,
    String? mobile,
    String? whatsapp,
    String? cnic,
    String? address,
    String? email,
    String? businessName,
    String? additionalContact,
    String? businessRegistrationNumber,
    String? ntn,
    double openingBalance = 0,
    String? notes,
    String? birthday,
  }) async {
    final cleanName = name.trim();
    if (id <= 0 || cleanName.isEmpty) {
      throw ArgumentError('Valid customer ID and name are required');
    }
    if (!openingBalance.isFinite) {
      throw ArgumentError('Invalid opening balance');
    }

    final db = await database;
    return db.update(
      'customers',
      {
        'name': cleanName,
        'mobile': mobile?.trim(),
        'whatsapp': whatsapp?.trim(),
        'cnic': cnic?.trim(),
        'address': address?.trim(),
        'email': email?.trim(),
        'business_name': businessName?.trim(),
        'additional_contact': additionalContact?.trim(),
        'business_registration_number': businessRegistrationNumber?.trim(),
        'ntn': ntn?.trim(),
        'opening_balance': openingBalance,
        'notes': notes?.trim(),
        'birthday': birthday?.trim(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteCustomer(int id) async {
    if (id <= 0) {
      throw ArgumentError('Invalid customer ID');
    }

    final db = await database;
    return db.transaction((txn) async {
      final sales = await txn.rawQuery(
        'SELECT COUNT(*) AS total FROM sales WHERE customer_id = ?',
        [id],
      );
      final payments = await txn.rawQuery(
        'SELECT COUNT(*) AS total FROM payments WHERE customer_id = ?',
        [id],
      );

      final saleCount = (sales.first['total'] as num).toInt();
      final paymentCount = (payments.first['total'] as num).toInt();

      if (saleCount > 0 || paymentCount > 0) {
        throw StateError(
          'This customer has linked sales or payments and cannot be deleted.',
        );
      }

      return txn.delete('customers', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<int> saveSale({
    required List<Map<String, dynamic>> items,
    int? customerId,
    String? walkInCustomerName,
    String? walkInCustomerMobile,
    double discount = 0,
    double tax = 0,
    double deliveryCharge = 0,
    double otherCharges = 0,
    double paid = 0,
    String paymentMethod = 'Cash',
    String? referenceNumber,
    String? notes,
    DateTime? saleDate,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Sale must contain at least one item');
    }
    if (!discount.isFinite ||
        discount < 0 ||
        !tax.isFinite ||
        tax < 0 ||
        !deliveryCharge.isFinite ||
        deliveryCharge < 0 ||
        !otherCharges.isFinite ||
        otherCharges < 0 ||
        !paid.isFinite ||
        paid < 0) {
      throw ArgumentError('Invalid discount, tax, charges or payment amount');
    }

    final db = await database;
    final now =
        (saleDate ?? DateTime.now().toUtc().add(const Duration(hours: 5)))
            .toIso8601String();

    return db.transaction((txn) async {
      int? resolvedCustomerId = customerId;
      final walkInName = walkInCustomerName?.trim() ?? '';
      final walkInMobile = walkInCustomerMobile?.trim() ?? '';

      if (resolvedCustomerId == null &&
          (walkInName.isNotEmpty || walkInMobile.isNotEmpty)) {
        if (walkInName.isEmpty) {
          throw ArgumentError('Walk-in customer name is required');
        }

        String digits(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');

        final mobileDigits = digits(walkInMobile);
        final existingCustomers = await txn.query('customers');
        List<Map<String, dynamic>> matches = [];

        if (mobileDigits.isNotEmpty) {
          matches = existingCustomers.where((customer) {
            final mobile = digits(customer['mobile']?.toString() ?? '');
            final whatsapp = digits(customer['whatsapp']?.toString() ?? '');
            return mobile == mobileDigits || whatsapp == mobileDigits;
          }).toList();
        } else {
          matches = existingCustomers.where((customer) {
            return (customer['name']?.toString().trim().toLowerCase() ?? '') ==
                walkInName.toLowerCase();
          }).toList();
        }

        if (matches.length > 1) {
          throw StateError(
            'Multiple customers match these details. Please select the customer from the customer list.',
          );
        }

        if (matches.length == 1) {
          final matchedCustomer = matches.first;
          final matchedName = matchedCustomer['name']?.toString().trim() ?? '';
          if (matchedName.toLowerCase() != walkInName.toLowerCase()) {
            throw StateError(
              'This mobile number belongs to "$matchedName". Select that customer from Existing Customer or check the name and mobile.',
            );
          }
          resolvedCustomerId = (matchedCustomer['id'] as num).toInt();
        } else {
          resolvedCustomerId = await txn.insert('customers', {
            'name': walkInName,
            'mobile': walkInMobile.isEmpty ? null : walkInMobile,
            'opening_balance': 0,
            'created_at': now,
          });
        }
      }

      if (resolvedCustomerId != null) {
        final customer = await txn.query(
          'customers',
          where: 'id = ?',
          whereArgs: [resolvedCustomerId],
          limit: 1,
        );
        if (customer.isEmpty) {
          throw StateError('Selected customer does not exist');
        }
      }

      final preparedItems = <Map<String, dynamic>>[];
      double subtotal = 0;

      for (final item in items) {
        final quantity = (item['quantity'] as num?)?.toDouble();
        final price = (item['price'] as num?)?.toDouble();
        final rawProductId = item['productId'];
        final productId =
            rawProductId == null ? null : (rawProductId as num).toInt();

        if (quantity == null ||
            !quantity.isFinite ||
            quantity <= 0 ||
            price == null ||
            !price.isFinite ||
            price < 0) {
          throw ArgumentError('Invalid item quantity or price');
        }

        String productName;
        String? category;
        String unit;
        double costPrice;

        if (productId != null) {
          final products = await txn.query(
            'products',
            where: 'id = ?',
            whereArgs: [productId],
            limit: 1,
          );

          if (products.isEmpty) {
            throw StateError('A selected product no longer exists');
          }

          final product = products.first;
          final stock = (product['quantity'] as num).toDouble();

          if (stock < quantity) {
            throw StateError(
              'Insufficient stock for ${product['name']}. Available: $stock',
            );
          }

          productName = product['name'] as String;
          category = product['category'] as String?;
          unit = product['unit'] as String? ?? 'pcs';
          costPrice = (product['purchase_price'] as num).toDouble();
        } else {
          productName = (item['productName'] as String? ?? '').trim();
          if (productName.isEmpty) {
            throw ArgumentError('Manual item name is required');
          }
          category = item['category'] as String?;
          unit = (item['unit'] as String? ?? 'pcs').trim();
          costPrice = 0;
        }

        final grossTotal = quantity * price;
        final itemDiscount = (item['itemDiscount'] as num?)?.toDouble() ?? 0;
        if (!grossTotal.isFinite ||
            !itemDiscount.isFinite ||
            itemDiscount < 0 ||
            itemDiscount > grossTotal) {
          throw ArgumentError('Invalid product discount');
        }
        final lineTotal = grossTotal - itemDiscount;
        if (!lineTotal.isFinite) {
          throw ArgumentError('Item total is too large');
        }

        subtotal += lineTotal;
        if (!subtotal.isFinite) {
          throw ArgumentError('Sale subtotal is too large');
        }

        preparedItems.add({
          'product_id': productId,
          'product_name': productName,
          'product_category': category,
          'unit': unit,
          'quantity': quantity,
          'price': price,
          'item_discount': itemDiscount,
          'cost_price': costPrice,
          'total': lineTotal,
        });
      }

      if (discount > subtotal) {
        throw ArgumentError('Discount cannot exceed subtotal');
      }

      final total = subtotal - discount + tax + deliveryCharge + otherCharges;
      if (!total.isFinite || paid > total) {
        throw ArgumentError('Paid amount cannot exceed bill total');
      }

      final remaining = total - paid;

      final status = remaining <= 0.000001
          ? 'Paid'
          : paid > 0
              ? 'Partial'
              : 'Unpaid';

      final temporaryBillNumber =
          'PENDING-${DateTime.now().microsecondsSinceEpoch}';

      final saleId = await txn.insert('sales', {
        'bill_number': temporaryBillNumber,
        'customer_id': resolvedCustomerId,
        'sale_date': now,
        'subtotal': subtotal,
        'discount': discount,
        'tax': tax,
        'delivery_charge': deliveryCharge,
        'other_charges': otherCharges,
        'reference_number': referenceNumber?.trim(),
        'notes': notes?.trim(),
        'total': total,
        'paid': paid,
        'remaining': remaining,
        'payment_status': status,
      });

      final billNumber = 'OB-${saleId.toString().padLeft(6, '0')}';
      await txn.update(
        'sales',
        {'bill_number': billNumber},
        where: 'id = ?',
        whereArgs: [saleId],
      );

      for (final item in preparedItems) {
        await txn.insert('sale_items', {'sale_id': saleId, ...item});

        final productId = item['product_id'] as int?;
        if (productId != null) {
          final quantity = item['quantity'] as double;

          final stockUpdated = await txn.rawUpdate(
            'UPDATE products SET quantity = quantity - ? '
            'WHERE id = ? AND quantity >= ?',
            [quantity, productId, quantity],
          );

          if (stockUpdated != 1) {
            throw StateError(
              'Insufficient stock or stock update failed for product ID $productId',
            );
          }

          await txn.insert('stock_movements', {
            'product_id': productId,
            'movement_type': 'Sale',
            'quantity': -quantity,
            'note': 'Sold in bill $billNumber',
            'movement_date': now,
          });
        }
      }

      if (paid > 0) {
        await txn.insert('payments', {
          'customer_id': resolvedCustomerId,
          'sale_id': saleId,
          'amount': paid,
          'payment_type': 'Sale Payment',
          'payment_method': paymentMethod,
          'payment_date': now,
          'payment_reference': referenceNumber?.trim(),
          'payment_email': (notes ?? '')
              .split('\n')
              .where((line) => line.startsWith('Payment Email:'))
              .map((line) => line.substring(14).trim())
              .firstOrNull,
          'bank_name': (notes ?? '')
              .split('\n')
              .where((line) => line.startsWith('Bank Name:'))
              .map((line) => line.substring(10).trim())
              .firstOrNull,
          'note': 'Initial payment for $billNumber',
        });
      }

      return saleId;
    });
  }

  /// Saves a customer credit invoice using the existing sales/payments tables.
  /// Product rows are optional; an amount is required when no rows are supplied.
  Future<int> saveUdhaar({
    required int customerId,
    double? amount,
    List<Map<String, dynamic>> items = const [],
    required double paid,
    String paymentMethod = 'Cash',
    String? paymentReference,
    String? paymentNote,
    DateTime? saleDate,
    DateTime? paymentDate,
    String? dueDate,
    String? notes,
  }) async {
    if (!paid.isFinite || paid < 0) {
      throw ArgumentError('Invalid initial payment amount');
    }

    final db = await database;
    final now =
        (saleDate ?? DateTime.now().toUtc().add(const Duration(hours: 5)))
            .toIso8601String();
    final cleanReference = paymentReference?.trim() ?? '';

    return db.transaction((txn) async {
      final customers = await txn.query(
        'customers',
        where: 'id = ?',
        whereArgs: [customerId],
        limit: 1,
      );
      if (customers.isEmpty) {
        throw StateError('Selected customer does not exist');
      }

      final preparedItems = <Map<String, dynamic>>[];
      double subtotal = 0;

      for (final item in items) {
        final quantity = (item['quantity'] as num?)?.toDouble();
        final price = (item['price'] as num?)?.toDouble();
        final rawProductId = item['productId'];
        final productId = rawProductId is num ? rawProductId.toInt() : null;

        if (quantity == null ||
            !quantity.isFinite ||
            quantity <= 0 ||
            price == null ||
            !price.isFinite ||
            price < 0) {
          throw ArgumentError('Invalid product quantity or price');
        }

        String productName;
        String? category;
        String unit;
        double costPrice;

        if (productId != null) {
          final products = await txn.query(
            'products',
            where: 'id = ?',
            whereArgs: [productId],
            limit: 1,
          );
          if (products.isEmpty) {
            throw StateError('A selected product no longer exists');
          }

          final product = products.first;
          final stock = (product['quantity'] as num).toDouble();
          if (stock < quantity) {
            throw StateError(
              'Insufficient stock for ${product['name']}. Available: $stock',
            );
          }

          productName = product['name'] as String;
          category = product['category'] as String?;
          unit = product['unit'] as String? ?? 'pcs';
          costPrice = (product['purchase_price'] as num?)?.toDouble() ?? 0;
        } else {
          productName = (item['productName'] as String? ?? '').trim();
          if (productName.isEmpty) {
            throw ArgumentError('Manual item name is required');
          }
          category = item['category'] as String?;
          unit = (item['unit'] as String? ?? 'pcs').trim();
          costPrice = 0;
        }

        final gross = quantity * price;
        final itemDiscount = (item['itemDiscount'] as num?)?.toDouble() ?? 0;
        if (!gross.isFinite ||
            !itemDiscount.isFinite ||
            itemDiscount < 0 ||
            itemDiscount > gross) {
          throw ArgumentError('Invalid product discount');
        }

        final lineTotal = gross - itemDiscount;
        subtotal += lineTotal;
        if (!subtotal.isFinite) {
          throw ArgumentError('Udhaar total is too large');
        }

        preparedItems.add({
          'product_id': productId,
          'product_name': productName,
          'product_category': category,
          'unit': unit,
          'quantity': quantity,
          'price': price,
          'item_discount': itemDiscount,
          'cost_price': costPrice,
          'total': lineTotal,
        });
      }

      final total = preparedItems.isEmpty ? (amount ?? 0) : subtotal;
      if (!total.isFinite || total <= 0) {
        throw ArgumentError('Udhaar amount must be greater than zero');
      }
      if (amount != null &&
          preparedItems.isNotEmpty &&
          (amount - total).abs() > 0.000001) {
        throw ArgumentError(
          'Udhaar amount must match the product rows total',
        );
      }
      if (paid > total) {
        throw ArgumentError('Initial payment cannot exceed Udhaar amount');
      }

      if (paid > 0 && cleanReference.isNotEmpty) {
        final duplicate = await txn.query(
          'payments',
          where: 'customer_id = ? AND payment_reference = ?',
          whereArgs: [customerId, cleanReference],
          limit: 1,
        );
        if (duplicate.isNotEmpty) {
          throw StateError('This payment reference is already recorded');
        }
      }

      final remaining = total - paid;
      final status = remaining <= 0.000001
          ? 'Paid'
          : paid > 0
              ? 'Partial'
              : 'Unpaid';

      final saleId = await txn.insert('sales', {
        'bill_number': 'PENDING-${DateTime.now().microsecondsSinceEpoch}',
        'customer_id': customerId,
        'sale_date': now,
        'subtotal': total,
        'discount': 0,
        'tax': 0,
        'delivery_charge': 0,
        'other_charges': 0,
        'reference_number': cleanReference.isEmpty ? null : cleanReference,
        'notes': notes?.trim(),
        'total': total,
        'paid': paid,
        'remaining': remaining,
        'payment_status': status,
        'udhaar_due_date': dueDate,
      });

      final billNumber = 'OB-${saleId.toString().padLeft(6, '0')}';
      await txn.update(
        'sales',
        {'bill_number': billNumber},
        where: 'id = ?',
        whereArgs: [saleId],
      );

      for (final item in preparedItems) {
        await txn.insert('sale_items', {
          'sale_id': saleId,
          ...item,
        });

        final productId = item['product_id'] as int?;
        if (productId != null) {
          final quantity = item['quantity'] as double;
          final changed = await txn.rawUpdate(
            'UPDATE products SET quantity = quantity - ? '
            'WHERE id = ? AND quantity >= ?',
            [quantity, productId, quantity],
          );
          if (changed != 1) {
            throw StateError(
              'Stock update failed for product ID $productId',
            );
          }

          await txn.insert('stock_movements', {
            'product_id': productId,
            'movement_type': 'Sale',
            'quantity': -quantity,
            'note': 'Sold in Udhaar invoice $billNumber',
            'movement_date': now,
          });
        }
      }

      if (paid > 0) {
        await txn.insert('payments', {
          'customer_id': customerId,
          'sale_id': saleId,
          'amount': paid,
          'payment_type': 'Sale Payment',
          'payment_method': paymentMethod,
          'payment_date': (paymentDate ?? DateTime.now()).toIso8601String(),
          'payment_reference': cleanReference.isEmpty ? null : cleanReference,
          'note': paymentNote?.trim().isNotEmpty == true
              ? paymentNote!.trim()
              : 'Initial payment for Udhaar invoice $billNumber',
        });
      }

      return saleId;
    });
  }

  Future<int> receivePayment({
    required int saleId,
    required double amount,
    String paymentMethod = 'Cash',
    String? note,
    DateTime? paymentDate,
    String? referenceNumber,
    String? paymentEmail,
    String? bankName,
  }) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Payment amount must be greater than zero.');
    }

    return database.then((db) async {
      return db.transaction((txn) async {
        final rows = await txn.query(
          'sales',
          where: 'id = ?',
          whereArgs: [saleId],
          limit: 1,
        );

        if (rows.isEmpty) {
          throw StateError('Sale not found.');
        }

        final sale = rows.first;
        final total = (sale['total'] as num).toDouble();
        final oldPaid = (sale['paid'] as num).toDouble();
        final remaining = (sale['remaining'] as num).toDouble();

        if (remaining <= 0) {
          throw StateError('This sale is already fully paid.');
        }

        if (amount > remaining) {
          throw StateError('Payment cannot exceed the remaining balance.');
        }

        final newPaid = oldPaid + amount;
        final newRemaining = (remaining - amount).clamp(0.0, total).toDouble();
        final status = newRemaining == 0 ? 'Paid' : 'Partial';
        final date = (paymentDate ?? DateTime.now()).toIso8601String();

        final updated = await txn.update(
          'sales',
          {
            'paid': newPaid,
            'remaining': newRemaining,
            'payment_status': status,
          },
          where: 'id = ? AND remaining = ?',
          whereArgs: [saleId, remaining],
        );

        if (updated != 1) {
          throw StateError('Sale balance update failed.');
        }

        return txn.insert('payments', {
          'customer_id': sale['customer_id'],
          'sale_id': saleId,
          'amount': amount,
          'payment_type': 'Received Payment',
          'payment_method': paymentMethod,
          'payment_date': date,
          'payment_reference': referenceNumber?.trim(),
          'payment_email': paymentEmail?.trim(),
          'bank_name': bankName?.trim(),
          'note': note,
        });
      });
    });
  }

  Future<void> deleteSaleSafely(int saleId) async {
    final db = await database;
    await db.transaction((txn) async {
      final sales = await txn.query('sales',
          where: 'id = ?', whereArgs: [saleId], limit: 1);
      if (sales.isEmpty) throw StateError('Sale not found.');
      final sale = sales.first;
      final bill = sale['bill_number'].toString();

      final returns = await txn.query(
        'sale_returns',
        where: 'sale_id = ?',
        whereArgs: [saleId],
        limit: 1,
      );
      if (returns.isNotEmpty) {
        throw StateError(
            'This bill has linked Sale Returns and cannot be deleted.');
      }

      final receivedPayments = await txn.query(
        'payments',
        where: "sale_id = ? AND payment_type = 'Received Payment'",
        whereArgs: [saleId],
        limit: 1,
      );
      if (receivedPayments.isNotEmpty) {
        throw StateError(
          'This bill has received payments. Reverse or settle those payments before deleting it.',
        );
      }

      final items = await txn
          .query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
      for (final item in items) {
        final productId = item['product_id'];
        if (productId != null) {
          final qty = (item['quantity'] as num).toDouble();
          await txn.rawUpdate(
              'UPDATE products SET quantity = quantity + ? WHERE id = ?',
              [qty, productId]);
          await txn.delete('stock_movements',
              where: "product_id = ? AND movement_type = 'Sale' AND note = ?",
              whereArgs: [productId, 'Sold in bill $bill']);
        }
      }

      await txn.delete('payments', where: 'sale_id = ?', whereArgs: [saleId]);
      await txn.delete('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
      await txn.delete('sales', where: 'id = ?', whereArgs: [saleId]);
    });
  }

  Future<void> updateSaleSafely({
    required int saleId,
    required List<Map<String, dynamic>> items,
    int? customerId,
    double discount = 0,
    double tax = 0,
    double deliveryCharge = 0,
    double otherCharges = 0,
    required double paid,
    String paymentMethod = 'Cash',
    String? referenceNumber,
    String? notes,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Sale must contain at least one item');
    }
    if (!discount.isFinite ||
        discount < 0 ||
        !tax.isFinite ||
        tax < 0 ||
        !deliveryCharge.isFinite ||
        deliveryCharge < 0 ||
        !otherCharges.isFinite ||
        otherCharges < 0 ||
        !paid.isFinite ||
        paid < 0) {
      throw ArgumentError('Invalid discount, tax, charges or payment amount');
    }

    final db = await database;
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5)).toIso8601String();

    await db.transaction((txn) async {
      final saleRows = await txn.query(
        'sales',
        where: 'id = ?',
        whereArgs: [saleId],
        limit: 1,
      );
      if (saleRows.isEmpty) throw StateError('Sale not found.');

      final sale = saleRows.first;
      final bill = sale['bill_number'].toString();

      final returns = await txn.query(
        'sale_returns',
        where: 'sale_id = ?',
        whereArgs: [saleId],
        limit: 1,
      );
      if (returns.isNotEmpty) {
        throw StateError(
            'This bill has linked Sale Returns and cannot be edited.');
      }

      final receivedRows = await txn.query(
        'payments',
        where: "sale_id = ? AND payment_type = 'Received Payment'",
        whereArgs: [saleId],
      );
      final receivedTotal = receivedRows.fold<double>(
        0,
        (sum, row) => sum + (row['amount'] as num).toDouble(),
      );

      if (receivedTotal > paid + 0.000001) {
        throw StateError(
          'Paid amount cannot be less than already received payments (Rs. ${receivedTotal.toStringAsFixed(2)}).',
        );
      }

      if (receivedRows.isNotEmpty && customerId != sale['customer_id']) {
        throw StateError(
            'Customer cannot be changed because this bill has received payments.');
      }

      if (customerId != null) {
        final customer = await txn.query(
          'customers',
          where: 'id = ?',
          whereArgs: [customerId],
          limit: 1,
        );
        if (customer.isEmpty)
          throw StateError('Selected customer does not exist.');
      }

      final oldItems = await txn.query(
        'sale_items',
        where: 'sale_id = ?',
        whereArgs: [saleId],
      );

      // Restore stock from the old bill before validating its replacement.
      for (final old in oldItems) {
        final productId = old['product_id'];
        if (productId != null) {
          await txn.rawUpdate(
            'UPDATE products SET quantity = quantity + ? WHERE id = ?',
            [(old['quantity'] as num).toDouble(), productId],
          );
        }
      }

      await txn.delete(
        'stock_movements',
        where: "movement_type = 'Sale' AND note = ?",
        whereArgs: ['Sold in bill $bill'],
      );

      final prepared = <Map<String, dynamic>>[];
      double subtotal = 0;

      for (final item in items) {
        final quantity = (item['quantity'] as num?)?.toDouble();
        final price = (item['price'] as num?)?.toDouble();
        final rawId = item['productId'];
        final productId = rawId == null ? null : (rawId as num).toInt();

        if (quantity == null ||
            !quantity.isFinite ||
            quantity <= 0 ||
            price == null ||
            !price.isFinite ||
            price < 0) {
          throw ArgumentError('Invalid item quantity or price');
        }

        String name;
        String? category;
        String unit;
        double costPrice;

        if (productId != null) {
          final rows = await txn.query(
            'products',
            where: 'id = ?',
            whereArgs: [productId],
            limit: 1,
          );
          if (rows.isEmpty)
            throw StateError('A selected product no longer exists.');
          final product = rows.first;
          final stock = (product['quantity'] as num).toDouble();
          if (stock < quantity) {
            throw StateError(
                'Insufficient stock for ${product['name']}. Available: $stock');
          }
          name = product['name'] as String;
          category = product['category'] as String?;
          unit = product['unit'] as String? ?? 'pcs';
          costPrice = (product['purchase_price'] as num).toDouble();
        } else {
          name = (item['productName'] as String? ?? '').trim();
          if (name.isEmpty) throw ArgumentError('Manual item name is required');
          category = item['category'] as String?;
          unit = (item['unit'] as String? ?? 'pcs').trim();
          costPrice = 0;
        }

        final grossTotal = quantity * price;
        final itemDiscount = (item['itemDiscount'] as num?)?.toDouble() ?? 0;
        if (!grossTotal.isFinite ||
            !itemDiscount.isFinite ||
            itemDiscount < 0 ||
            itemDiscount > grossTotal) {
          throw ArgumentError('Invalid product discount');
        }
        final lineTotal = grossTotal - itemDiscount;
        if (!lineTotal.isFinite) throw ArgumentError('Item total is too large');
        subtotal += lineTotal;
        if (!subtotal.isFinite)
          throw ArgumentError('Sale subtotal is too large');

        prepared.add({
          'product_id': productId,
          'product_name': name,
          'product_category': category,
          'unit': unit,
          'quantity': quantity,
          'price': price,
          'item_discount': itemDiscount,
          'cost_price': costPrice,
          'total': lineTotal,
        });
      }

      if (discount > subtotal)
        throw ArgumentError('Discount cannot exceed subtotal');
      final total = subtotal - discount + tax + deliveryCharge + otherCharges;
      if (!total.isFinite || total < 0 || paid > total) {
        throw ArgumentError('Paid amount cannot exceed bill total');
      }
      final remaining = total - paid;

      final status = remaining <= 0.000001
          ? 'Paid'
          : paid > 0
              ? 'Partial'
              : 'Unpaid';

      await txn.update(
          'sales',
          {
            'customer_id': customerId,
            'subtotal': subtotal,
            'discount': discount,
            'tax': tax,
            'delivery_charge': deliveryCharge,
            'other_charges': otherCharges,
            'reference_number': referenceNumber?.trim(),
            'notes': notes?.trim(),
            'total': total,
            'paid': paid,
            'remaining': remaining,
            'payment_status': status,
          },
          where: 'id = ?',
          whereArgs: [saleId]);

      await txn.delete('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);

      for (final item in prepared) {
        await txn.insert('sale_items', {'sale_id': saleId, ...item});
        final productId = item['product_id'] as int?;
        if (productId != null) {
          final quantity = item['quantity'] as double;
          final changed = await txn.rawUpdate(
            'UPDATE products SET quantity = quantity - ? WHERE id = ? AND quantity >= ?',
            [quantity, productId, quantity],
          );
          if (changed != 1)
            throw StateError('Stock update failed for product ID $productId.');

          await txn.insert('stock_movements', {
            'product_id': productId,
            'movement_type': 'Sale',
            'quantity': -quantity,
            'note': 'Sold in bill $bill',
            'movement_date': now,
          });
        }
      }

      final initialPayment = paid - receivedTotal;
      final oldInitial = await txn.query(
        'payments',
        where: "sale_id = ? AND payment_type = 'Sale Payment'",
        whereArgs: [saleId],
        limit: 1,
      );

      if (initialPayment > 0.000001) {
        final paymentData = {
          'customer_id': customerId,
          'sale_id': saleId,
          'amount': initialPayment,
          'payment_type': 'Sale Payment',
          'payment_method': paymentMethod,
          'payment_date': now,
          'payment_reference': referenceNumber?.trim(),
          'payment_email': (notes ?? '')
              .split('\n')
              .where((line) => line.startsWith('Payment Email:'))
              .map((line) => line.substring(14).trim())
              .firstOrNull,
          'bank_name': (notes ?? '')
              .split('\n')
              .where((line) => line.startsWith('Bank Name:'))
              .map((line) => line.substring(10).trim())
              .firstOrNull,
          'note': 'Initial payment for $bill',
        };
        if (oldInitial.isEmpty) {
          await txn.insert('payments', paymentData);
        } else {
          await txn.update(
            'payments',
            paymentData,
            where: 'id = ?',
            whereArgs: [oldInitial.first['id']],
          );
        }
      } else if (oldInitial.isNotEmpty) {
        await txn.delete(
          'payments',
          where: 'id = ?',
          whereArgs: [oldInitial.first['id']],
        );
      }
    });
  }

  Future<List<Map<String, dynamic>>> getSalesHistoryForNewSale({
    String search = '',
    String status = 'All',
  }) async {
    final db = await database;
    final where = <String>[];
    final args = <dynamic>[];

    if (search.trim().isNotEmpty) {
      where.add('''
        (sales.bill_number LIKE ?
        OR customers.name LIKE ?
        OR customers.mobile LIKE ?
        OR CAST(customers.id AS TEXT) LIKE ?)
      ''');
      final term = '%${search.trim()}%';
      args.addAll([term, term, term, term]);
    }

    switch (status) {
      case 'Full Paid':
      case 'Paid':
        where.add("LOWER(sales.payment_status) = 'paid'");
        break;
      case 'Partial Paid':
      case 'Partial':
      case 'Partial Payments':
        where.add("LOWER(sales.payment_status) = 'partial'");
        break;
      case 'Unpaid':
      case 'Pending':
        where.add("LOWER(sales.payment_status) = 'unpaid'");
        break;
      case 'Udhaar':
      case 'Udhaar Bills':
        where.add('COALESCE(sales.remaining, 0) > 0');
        break;
      case 'Overdue':
      case 'Overdue Udhaar':
      case 'Overdue Bills':
        where.add('''
          COALESCE(sales.remaining, 0) > 0
          AND sales.udhaar_due_date IS NOT NULL
          AND date(sales.udhaar_due_date) < date('now', 'localtime')
        ''');
        break;
      case 'Returned':
      case 'Returned Bills':
        where.add('''
          EXISTS (
            SELECT 1 FROM sale_returns sr
            WHERE sr.sale_id = sales.id
            AND sr.status NOT IN ('Rejected', 'Cancelled')
          )
        ''');
        break;
      case 'All':
        break;
      default:
        throw ArgumentError('Unsupported sales history filter: $status');
    }

    return db.rawQuery('''
      SELECT sales.*,
             customers.name AS customer_name,
             customers.mobile AS customer_mobile
      FROM sales
      LEFT JOIN customers ON customers.id = sales.customer_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY sales.sale_date DESC, sales.id DESC
    ''', args);
  }

  Future<Map<String, dynamic>> getSalesHistorySummaryForNewSale() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        COUNT(*) AS total_invoices,
        COALESCE(SUM(COALESCE(paid, 0)), 0) AS total_received,
        COALESCE(SUM(CASE WHEN LOWER(payment_status) = 'paid'
          THEN 1 ELSE 0 END), 0) AS full_paid,
        COALESCE(SUM(CASE WHEN LOWER(payment_status) = 'partial'
          THEN 1 ELSE 0 END), 0) AS partial_paid,
        COALESCE(SUM(CASE WHEN LOWER(payment_status) = 'unpaid'
          THEN 1 ELSE 0 END), 0) AS unpaid,
        COALESCE(SUM(CASE
          WHEN udhaar_due_date IS NOT NULL
          AND COALESCE(remaining, 0) > 0
          THEN 1 ELSE 0 END), 0) AS udhaar,
        COALESCE(SUM(CASE
          WHEN udhaar_due_date IS NOT NULL
          AND COALESCE(remaining, 0) <= 0
          THEN 1 ELSE 0 END), 0) AS udhaar_paid
      FROM sales
    ''');
    return rows.isEmpty ? <String, dynamic>{} : rows.first;
  }

  Future<Map<String, dynamic>?> getSaleDetails(int saleId) async {
    final db = await database;
    final saleRows = await db.rawQuery(
      '''
      SELECT sales.*, customers.name AS customer_name,
             customers.mobile AS customer_mobile,
             customers.address AS customer_address,
             customers.whatsapp AS customer_whatsapp
      FROM sales
      LEFT JOIN customers ON customers.id = sales.customer_id
      WHERE sales.id = ?
    ''',
      [saleId],
    );
    if (saleRows.isEmpty) return null;

    final items = await db.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [saleId],
      orderBy: 'id ASC',
    );
    final payments = await db.query(
      'payments',
      where: 'sale_id = ?',
      whereArgs: [saleId],
      orderBy: 'id ASC',
    );

    return {'sale': saleRows.first, 'items': items, 'payments': payments};
  }

  Future<Map<String, dynamic>> saveSaleReturnDraft({
    int? draftId,
    String? invoiceNumber,
    required Map<String, dynamic> formData,
  }) async {
    final db = await database;
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5)).toIso8601String();
    final encoded = jsonEncode(formData);
    final invoice = invoiceNumber?.trim();

    return db.transaction((txn) async {
      if (draftId != null) {
        final existing = await txn.query(
          'sale_return_drafts',
          where: 'id = ?',
          whereArgs: [draftId],
          limit: 1,
        );

        if (existing.isEmpty) {
          throw StateError('Draft not found.');
        }

        await txn.update(
          'sale_return_drafts',
          {
            'invoice_number': invoice?.isEmpty == true ? null : invoice,
            'form_data': encoded,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [draftId],
        );

        return {
          'id': draftId,
          'draft_number': existing.first['draft_number'],
          'status': 'Draft',
        };
      }

      final stamp = DateTime.now().microsecondsSinceEpoch;
      final draftNumber = 'DRF-$stamp';

      final id = await txn.insert('sale_return_drafts', {
        'draft_number': draftNumber,
        'invoice_number': invoice?.isEmpty == true ? null : invoice,
        'form_data': encoded,
        'status': 'Draft',
        'created_at': now,
        'updated_at': now,
      });

      return {'id': id, 'draft_number': draftNumber, 'status': 'Draft'};
    });
  }

  Future<List<Map<String, dynamic>>> getSaleReturnDrafts() async {
    final db = await database;
    final rows = await db.query(
      'sale_return_drafts',
      where: "status = 'Draft'",
      orderBy: 'updated_at DESC',
    );

    return rows.map((row) {
      final result = Map<String, dynamic>.from(row);
      result['form_data'] = Map<String, dynamic>.from(
        jsonDecode(row['form_data'] as String) as Map,
      );
      return result;
    }).toList();
  }

  Future<Map<String, dynamic>?> getSaleReturnDraft(int draftId) async {
    final db = await database;
    final rows = await db.query(
      'sale_return_drafts',
      where: "id = ? AND status = 'Draft'",
      whereArgs: [draftId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    final result = Map<String, dynamic>.from(rows.first);
    result['form_data'] = Map<String, dynamic>.from(
      jsonDecode(rows.first['form_data'] as String) as Map,
    );
    return result;
  }

  Future<int> deleteSaleReturnDraft(int draftId) async {
    final db = await database;
    return db.delete(
      'sale_return_drafts',
      where: "id = ? AND status = 'Draft'",
      whereArgs: [draftId],
    );
  }

  Future<Map<String, dynamic>?> getSaleForReturn(String invoiceNumber) async {
    final db = await database;
    final invoice = invoiceNumber.trim();
    if (invoice.isEmpty) return null;

    final sales = await db.rawQuery(
      '''
      SELECT sales.*,
             customers.name AS customer_name,
             customers.mobile AS customer_mobile
      FROM sales
      LEFT JOIN customers ON customers.id = sales.customer_id
      WHERE sales.bill_number = ? COLLATE NOCASE
      LIMIT 1
    ''',
      [invoice],
    );

    if (sales.isEmpty) return null;
    final sale = sales.first;
    final saleId = sale['id'] as int;

    final items = await db.rawQuery(
      '''
      SELECT sale_items.*,
        COALESCE((
          SELECT SUM(sri.return_quantity)
          FROM sale_return_items sri
          INNER JOIN sale_returns sr ON sr.id = sri.return_id
          WHERE sri.sale_item_id = sale_items.id
            AND sr.status NOT IN ('Rejected', 'Cancelled')
        ), 0) AS previously_returned_quantity
      FROM sale_items
      WHERE sale_items.sale_id = ?
      ORDER BY id ASC
    ''',
      [saleId],
    );

    final returnItems = items.map((item) {
      final sold = (item['quantity'] as num).toDouble();
      final returned = (item['previously_returned_quantity'] as num).toDouble();
      return {
        ...item,
        'available_return_quantity': (sold - returned).clamp(0.0, sold),
      };
    }).toList();

    return {'sale': sale, 'items': returnItems};
  }

  Future<Map<String, dynamic>> createSaleReturnRequest({
    required String invoiceNumber,
    required List<Map<String, dynamic>> items,
    required String refundMethod,
    String? reason,
    String? requesterId,
  }) async {
    final invoice = invoiceNumber.trim();
    final method = refundMethod.trim();

    if (invoice.isEmpty) {
      throw ArgumentError('Invoice number is required.');
    }
    if (items.isEmpty) {
      throw ArgumentError('At least one return item is required.');
    }
    if (method.isEmpty) {
      throw ArgumentError('Refund method is required.');
    }

    final db = await database;
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5)).toIso8601String();

    return db.transaction((txn) async {
      final sales = await txn.query(
        'sales',
        where: 'bill_number = ? COLLATE NOCASE',
        whereArgs: [invoice],
        limit: 1,
      );

      if (sales.isEmpty) {
        throw StateError('Original sale invoice was not found.');
      }

      final sale = sales.first;
      final saleId = (sale['id'] as num).toInt();

      final soldItems = await txn.query(
        'sale_items',
        where: 'sale_id = ?',
        whereArgs: [saleId],
      );

      final soldById = <int, Map<String, dynamic>>{};
      for (final soldItem in soldItems) {
        soldById[(soldItem['id'] as num).toInt()] = soldItem;
      }

      final seenItemIds = <int>{};
      final preparedItems = <Map<String, dynamic>>[];
      double returnedGross = 0;

      final originalSubtotal = (sale['subtotal'] as num).toDouble();
      final originalDiscount = (sale['discount'] as num).toDouble();
      final originalTax = (sale['tax'] as num).toDouble();

      if (originalSubtotal <= 0 ||
          !originalSubtotal.isFinite ||
          !originalDiscount.isFinite ||
          !originalTax.isFinite) {
        throw StateError('Original sale totals are invalid.');
      }

      for (final entry in items) {
        final rawId = entry['sale_item_id'];
        final rawQuantity = entry['return_quantity'];

        if (rawId is! num || rawQuantity is! num) {
          throw ArgumentError('Invalid return item data.');
        }

        final saleItemId = rawId.toInt();
        final quantity = rawQuantity.toDouble();
        final condition = (entry['item_condition'] ?? '').toString().trim();

        if (!quantity.isFinite || quantity <= 0) {
          throw ArgumentError('Return quantity must be greater than zero.');
        }
        if (condition.isEmpty) {
          throw ArgumentError('Item condition is required.');
        }
        if (!seenItemIds.add(saleItemId)) {
          throw ArgumentError('Duplicate sale item in return request.');
        }

        final soldItem = soldById[saleItemId];
        if (soldItem == null) {
          throw ArgumentError('Return item does not belong to this invoice.');
        }

        final soldQuantity = (soldItem['quantity'] as num).toDouble();

        final previousRows = await txn.rawQuery(
          """
          SELECT COALESCE(SUM(sri.return_quantity), 0) AS returned
          FROM sale_return_items sri
          INNER JOIN sale_returns sr ON sr.id = sri.return_id
          WHERE sri.sale_item_id = ?
            AND sr.status NOT IN ('Rejected', 'Cancelled')
        """,
          [saleItemId],
        );

        final previouslyReturned =
            (previousRows.first['returned'] as num).toDouble();

        final available = (soldQuantity - previouslyReturned).clamp(
          0.0,
          soldQuantity,
        );

        if (quantity > available + 0.000001) {
          throw StateError(
            'Return quantity exceeds available quantity for '
            '${soldItem['product_name']}. Available: $available',
          );
        }

        final unitPrice = (soldItem['price'] as num).toDouble();
        final lineTotal = quantity * unitPrice;

        if (!lineTotal.isFinite) {
          throw ArgumentError('Return amount is too large.');
        }

        returnedGross += lineTotal;
        if (!returnedGross.isFinite) {
          throw ArgumentError('Total return amount is too large.');
        }

        preparedItems.add({
          'sale_item_id': saleItemId,
          'product_id': soldItem['product_id'],
          'product_name': soldItem['product_name'],
          'sold_quantity': soldQuantity,
          'previously_returned_quantity': previouslyReturned,
          'return_quantity': quantity,
          'unit_price': unitPrice,
          'item_condition': condition,
        });
      }

      final returnRatio = returnedGross / originalSubtotal;
      final allocatedDiscount = originalDiscount * returnRatio;
      final allocatedTax = originalTax * returnRatio;
      final totalAmount = (returnedGross - allocatedDiscount + allocatedTax)
          .clamp(0.0, returnedGross + allocatedTax)
          .toDouble();

      if (!totalAmount.isFinite) {
        throw ArgumentError('Calculated refund amount is invalid.');
      }

      final previousRefundRows = await txn.rawQuery(
        "SELECT COALESCE(SUM(total_amount), 0) AS refunded "
        "FROM sale_returns WHERE sale_id = ? "
        "AND status NOT IN ('Rejected', 'Cancelled')",
        [saleId],
      );
      final previousRefunded =
          (previousRefundRows.first['refunded'] as num).toDouble();
      final remainingRefund =
          ((sale['total'] as num).toDouble() - previousRefunded).clamp(
        0.0,
        double.infinity,
      );

      if (totalAmount > remainingRefund + 0.000001) {
        throw StateError(
          'Refund exceeds remaining refundable bill amount: $remainingRefund',
        );
      }

      final stamp = DateTime.now().microsecondsSinceEpoch;
      final returnNumber = 'RET-$stamp';
      final refundId = 'REF-$stamp';
      final cleanReason = reason?.trim();

      final returnId = await txn.insert('sale_returns', {
        'return_number': returnNumber,
        'refund_id': refundId,
        'sale_id': saleId,
        'customer_id': sale['customer_id'],
        'return_date': now,
        'total_amount': totalAmount,
        'refund_method': method,
        'reason': cleanReason,
        'status': 'Pending',
        'requester_id': requesterId,
      });

      for (final item in preparedItems) {
        await txn.insert('sale_return_items', {
          'return_id': returnId,
          ...item,
          'stock_restored': 0,
        });
      }

      await txn.insert('refund_transactions', {
        'refund_id': refundId,
        'return_id': returnId,
        'sale_id': saleId,
        'amount': totalAmount,
        'method': method,
        'reason': cleanReason,
        'status': 'Pending',
        'created_at': now,
      });

      await txn.insert('refund_audit', {
        'return_id': returnId,
        'refund_id': refundId,
        'action': 'REQUEST_CREATED',
        'amount': totalAmount,
        'method': method,
        'actor_id': requesterId,
        'event_time': now,
        'notes': cleanReason,
      });

      return {
        'return_id': returnId,
        'return_number': returnNumber,
        'refund_id': refundId,
        'sale_id': saleId,
        'invoice_number': sale['bill_number'],
        'total_amount': totalAmount,
        'status': 'Pending',
      };
    });
  }

  Future<List<Map<String, dynamic>>> getSaleReturnHistory() async {
    final db = await database;
    return db.rawQuery('''
      SELECT
        sr.id,
        sr.return_number,
        sr.refund_id,
        sr.sale_id,
        sr.return_date,
        sr.total_amount,
        COALESCE(rt.amount, 0) AS refund_amount,
        (
          SELECT COALESCE(SUM(sri.return_quantity), 0)
          FROM sale_return_items sri
          WHERE sri.return_id = sr.id
        ) AS returned_items,
        sr.refund_method,
        sr.reason,
        sr.status,
        s.bill_number,
        COALESCE(c.name, 'Walk-in Customer') AS customer_name,
        rt.status AS refund_status
      FROM sale_returns sr
      INNER JOIN sales s ON s.id = sr.sale_id
      LEFT JOIN customers c ON c.id = sr.customer_id
      LEFT JOIN refund_transactions rt ON rt.refund_id = sr.refund_id
      ORDER BY sr.id DESC
    ''');
  }

  Future<Map<String, dynamic>> approveSaleReturn({
    required int returnId,
    String? approverId,
  }) async {
    final db = await database;
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5)).toIso8601String();

    return db.transaction((txn) async {
      final rows = await txn.query(
        'sale_returns',
        where: 'id = ?',
        whereArgs: [returnId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Return request not found.');
      }

      final request = rows.first;
      if (request['status'] != 'Pending') {
        throw StateError('Only Pending returns can be approved.');
      }

      final refundId = request['refund_id'] as String;
      final refunds = await txn.query(
        'refund_transactions',
        where: 'refund_id = ? AND status = ?',
        whereArgs: [refundId, 'Pending'],
        limit: 1,
      );
      if (refunds.isEmpty) {
        throw StateError('Pending refund transaction not found.');
      }

      final returnItems = await txn.query(
        'sale_return_items',
        where: 'return_id = ?',
        whereArgs: [returnId],
      );
      if (returnItems.isEmpty) {
        throw StateError('Return request has no items.');
      }

      for (final item in returnItems) {
        if ((item['stock_restored'] as num).toInt() != 0) {
          throw StateError('Return item was already processed.');
        }

        final quantity = (item['return_quantity'] as num).toDouble();
        final productId = item['product_id'] as int?;
        final condition =
            (item['item_condition'] ?? '').toString().trim().toLowerCase();

        if (quantity <= 0 || !quantity.isFinite) {
          throw StateError('Invalid return quantity.');
        }

        if (condition == 'good') {
          if (productId != null) {
            final changed = await txn.rawUpdate(
              'UPDATE products SET quantity = quantity + ? WHERE id = ?',
              [quantity, productId],
            );
            if (changed != 1) {
              throw StateError('Could not restore returned product stock.');
            }
            await txn.insert('stock_movements', {
              'product_id': productId,
              'movement_type': 'Sales Return',
              'quantity': quantity,
              'note': 'Approved return $refundId',
              'movement_date': now,
            });
          }
        } else if ({
          'damaged',
          'defective',
          'expired',
          'opened/used',
          'quarantine',
        }.contains(condition)) {
          await txn.insert('damaged_stock', {
            'return_id': returnId,
            'return_item_id': item['id'],
            'product_id': productId,
            'product_name': item['product_name'],
            'quantity': quantity,
            'item_condition': condition,
            'recorded_at': now,
            'notes': 'Approved non-sellable return $refundId',
          });
        } else {
          throw StateError('Unknown item condition: $condition');
        }

        await txn.update(
          'sale_return_items',
          {'stock_restored': 1},
          where: 'id = ? AND stock_restored = 0',
          whereArgs: [item['id']],
        );
      }

      await txn.update(
        'sale_returns',
        {'status': 'Approved', 'approver_id': approverId},
        where: 'id = ? AND status = ?',
        whereArgs: [returnId, 'Pending'],
      );

      await txn.update(
        'refund_transactions',
        {'status': 'Processing'},
        where: 'refund_id = ? AND status = ?',
        whereArgs: [refundId, 'Pending'],
      );

      await txn.insert('refund_audit', {
        'return_id': returnId,
        'refund_id': refundId,
        'action': 'RETURN_APPROVED_REFUND_PROCESSING',
        'amount': request['total_amount'],
        'method': request['refund_method'],
        'actor_id': approverId,
        'event_time': now,
        'notes':
            'Return approved; refund is awaiting actual payment processing.',
      });

      return {
        'return_id': returnId,
        'refund_id': refundId,
        'status': 'Approved',
        'refund_status': 'Processing',
      };
    });
  }

  Future<Map<String, dynamic>> processSaleReturnRefund({
    required int returnId,
    required String paymentReference,
    String? processorId,
    String? notes,
  }) async {
    final reference = paymentReference.trim();
    if (reference.isEmpty) {
      throw ArgumentError('Payment reference is required.');
    }

    final db = await database;
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5)).toIso8601String();

    return db.transaction((txn) async {
      final returns = await txn.query(
        'sale_returns',
        where: 'id = ?',
        whereArgs: [returnId],
        limit: 1,
      );

      if (returns.isEmpty) {
        throw StateError('Return request not found.');
      }

      final request = returns.first;
      if (request['status'] != 'Approved') {
        throw StateError('Only approved returns can be refunded.');
      }

      final refundId = request['refund_id'].toString();
      final refunds = await txn.query(
        'refund_transactions',
        where: 'refund_id = ?',
        whereArgs: [refundId],
        limit: 1,
      );

      if (refunds.isEmpty) {
        throw StateError('Refund transaction not found.');
      }

      final refund = refunds.first;
      if (refund['status'] != 'Processing') {
        throw StateError('Refund must be in Processing status.');
      }

      await txn.update(
        'refund_transactions',
        {
          'status': 'Completed',
          'completed_at': now,
          'verified_by': processorId,
          'payment_reference': reference,
        },
        where: 'refund_id = ? AND status = ?',
        whereArgs: [refundId, 'Processing'],
      );

      await txn.insert('refund_audit', {
        'return_id': returnId,
        'refund_id': refundId,
        'action': 'REFUND_COMPLETED',
        'amount': refund['amount'],
        'method': refund['method'],
        'actor_id': processorId,
        'event_time': now,
        'notes': notes?.trim().isNotEmpty == true
            ? notes!.trim()
            : 'Refund payment completed. Reference: $reference',
      });

      return {
        'return_id': returnId,
        'refund_id': refundId,
        'status': 'Approved',
        'refund_status': 'Completed',
        'payment_reference': reference,
        'completed_at': now,
      };
    });
  }

  Future<Map<String, dynamic>> rejectSaleReturn({
    required int returnId,
    String? reviewerId,
    String? reason,
  }) async {
    final db = await database;
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5)).toIso8601String();

    return db.transaction((txn) async {
      final returns = await txn.query(
        'sale_returns',
        where: 'id = ?',
        whereArgs: [returnId],
        limit: 1,
      );

      if (returns.isEmpty) {
        throw StateError('Return request not found.');
      }

      final request = returns.first;
      if (request['status'] != 'Pending') {
        throw StateError('Only Pending returns can be rejected.');
      }

      final refundId = request['refund_id'].toString();
      final refunds = await txn.query(
        'refund_transactions',
        where: 'refund_id = ?',
        whereArgs: [refundId],
        limit: 1,
      );

      if (refunds.isEmpty || refunds.first['status'] != 'Pending') {
        throw StateError('Pending refund transaction not found.');
      }

      final refund = refunds.first;

      await txn.update(
        'sale_returns',
        {'status': 'Rejected'},
        where: 'id = ? AND status = ?',
        whereArgs: [returnId, 'Pending'],
      );

      await txn.update(
        'refund_transactions',
        {'status': 'Rejected'},
        where: 'refund_id = ? AND status = ?',
        whereArgs: [refundId, 'Pending'],
      );

      await txn.insert('refund_audit', {
        'return_id': returnId,
        'refund_id': refundId,
        'action': 'RETURN_REJECTED',
        'amount': refund['amount'],
        'method': refund['method'],
        'actor_id': reviewerId,
        'event_time': now,
        'notes': reason?.trim().isNotEmpty == true
            ? reason!.trim()
            : 'Return request rejected.',
      });

      return {
        'return_id': returnId,
        'refund_id': refundId,
        'status': 'Rejected',
        'refund_status': 'Rejected',
      };
    });
  }

  Future<void> cancelSaleReturn({
    required int returnId,
    String? reason,
  }) async {
    final db = await database;
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5)).toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'sale_returns',
        where: 'id = ?',
        whereArgs: [returnId],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Return request not found.');
      if (rows.first['status'] != 'Pending') {
        throw StateError('Only Pending returns can be cancelled.');
      }

      final refundId = rows.first['refund_id'].toString();
      final refunds = await txn.query(
        'refund_transactions',
        where: 'refund_id = ?',
        whereArgs: [refundId],
        limit: 1,
      );
      if (refunds.isEmpty || refunds.first['status'] != 'Pending') {
        throw StateError('Pending refund transaction not found.');
      }

      await txn.update(
        'sale_returns',
        {'status': 'Cancelled'},
        where: 'id = ? AND status = ?',
        whereArgs: [returnId, 'Pending'],
      );
      await txn.update(
        'refund_transactions',
        {'status': 'Cancelled'},
        where: 'refund_id = ? AND status = ?',
        whereArgs: [refundId, 'Pending'],
      );
      await txn.insert('refund_audit', {
        'return_id': returnId,
        'refund_id': refundId,
        'action': 'RETURN_CANCELLED',
        'amount': refunds.first['amount'],
        'method': refunds.first['method'],
        'event_time': now,
        'notes': reason?.trim().isNotEmpty == true
            ? reason!.trim()
            : 'Pending return cancelled.',
      });
    });
  }

  Future<int> savePurchase({
    required int supplierId,
    required String supplierName,
    required String purchaseDate,
    required double subtotal,
    required double paid,
    required String referenceNumber,
    required String notes,
    required List<Map<String, dynamic>> items,
  }) async {
    if (items.isEmpty || subtotal <= 0 || paid < 0 || paid > subtotal) {
      throw ArgumentError('Purchase details ya payment amount valid nahi.');
    }
    final db = await database;
    return db.transaction((txn) async {
      final now = DateTime.now();
      final number = 'PUR-${now.millisecondsSinceEpoch}';
      final remaining = subtotal - paid;
      final purchaseId = await txn.insert('purchases', {
        'purchase_number': number,
        'supplier_id': supplierId,
        'supplier_name': supplierName,
        'purchase_date': purchaseDate,
        'subtotal': subtotal,
        'total': subtotal,
        'paid': paid,
        'remaining': remaining,
        'reference_number': referenceNumber.trim(),
        'notes': notes.trim(),
      });
      if (paid > 0) {
        await txn.insert('supplier_payments', {
          'supplier_id': supplierId,
          'amount': paid,
          'payment_method': 'Not specified (Purchase Entry)',
          'payment_date': _financialDateTime(),
          'reference_number': referenceNumber.trim(),
          'note': 'Initial payment recorded with purchase ' + number,
        });
      }

      for (final item in items) {
        final quantity = (item['quantity'] as num).toDouble();
        final price = (item['price'] as num).toDouble();
        final productId = (item['product_id'] as num).toInt();
        if (quantity <= 0 || price < 0) {
          throw ArgumentError('Product quantity ya price valid nahi.');
        }
        await txn.insert('purchase_items', {
          'purchase_id': purchaseId,
          'product_id': productId,
          'product_name': item['product_name'],
          'unit': item['unit'] ?? 'pcs',
          'quantity': quantity,
          'price': price,
          'total': quantity * price,
        });
        final updated = await txn.rawUpdate(
          'UPDATE products SET quantity = quantity + ?, purchase_price = ? WHERE id = ?',
          [quantity, price, productId],
        );
        if (updated != 1) {
          throw StateError('Selected product database mein nahi mila.');
        }
        await txn.insert('stock_movements', {
          'product_id': productId,
          'movement_type': 'Purchase',
          'quantity': quantity,
          'note': 'Purchase $number',
          'movement_date': purchaseDate,
        });
      }
      if (remaining > 0) {
        await txn.rawUpdate(
          'UPDATE suppliers SET balance = balance + ? WHERE id = ?',
          [remaining, supplierId],
        );
      }
      return purchaseId;
    });
  }

  Future<List<Map<String, dynamic>>> getPurchases() async {
    final db = await database;
    return db.query('purchases', orderBy: 'id DESC');
  }

  String _financialDateTime() =>
      DateTime.now().toUtc().add(const Duration(hours: 5)).toIso8601String();

  Future<int> recordCustomerUdhaarPayment({
    required int customerId,
    required double amount,
    required String paymentMethod,
    String? referenceNumber,
    String? note,
  }) async {
    if (customerId <= 0 ||
        !amount.isFinite ||
        amount <= 0 ||
        paymentMethod.trim().isEmpty) {
      throw ArgumentError(
          'Valid customer, amount and payment method required.');
    }
    final db = await database;
    return db.transaction((txn) async {
      final customer = await txn.query('customers',
          where: 'id = ?', whereArgs: [customerId], limit: 1);
      if (customer.isEmpty) throw StateError('Customer not found.');
      final sales = await txn.query('sales',
          columns: ['id', 'total', 'paid', 'remaining'],
          where: 'customer_id = ? AND remaining > 0',
          whereArgs: [customerId],
          orderBy: 'sale_date ASC, id ASC');
      var left = amount;
      var firstPaymentId = 0;
      for (final sale in sales) {
        if (left <= 0) break;
        final remaining = (sale['remaining'] as num?)?.toDouble() ?? 0;
        final paidNow = math.min(left, remaining).toDouble();
        final newPaid = ((sale['paid'] as num?)?.toDouble() ?? 0) + paidNow;
        final newRemaining = remaining - paidNow;
        await txn.update(
            'sales',
            {
              'paid': newPaid,
              'remaining': newRemaining,
              'payment_status': newRemaining <= 0 ? 'Paid' : 'Partial',
            },
            where: 'id = ?',
            whereArgs: [sale['id']]);
        final id = await txn.insert('payments', {
          'customer_id': customerId,
          'sale_id': sale['id'],
          'amount': paidNow,
          'payment_type': 'Udhaar Recovery',
          'payment_method': paymentMethod.trim(),
          'payment_date': _financialDateTime(),
          'note': note?.trim(),
          'payment_reference': referenceNumber?.trim(),
        });
        if (firstPaymentId == 0) firstPaymentId = id;
        left -= paidNow;
      }
      if (left > 0) {
        final id = await txn.insert('payments', {
          'customer_id': customerId,
          'sale_id': null,
          'amount': left,
          'payment_type': 'Opening Balance Recovery / Advance',
          'payment_method': paymentMethod.trim(),
          'payment_date': _financialDateTime(),
          'note': note?.trim(),
          'payment_reference': referenceNumber?.trim(),
        });
        if (firstPaymentId == 0) firstPaymentId = id;
      }
      return firstPaymentId;
    });
  }

  Future<int> recordInvoiceUdhaarPayment({
    required int saleId,
    required int expectedCustomerId,
    required double amount,
    required String paymentMethod,
    String? referenceNumber,
    String? note,
    DateTime? paymentDate,
  }) async {
    if (saleId <= 0 ||
        !amount.isFinite ||
        amount <= 0 ||
        paymentMethod.trim().isEmpty) {
      throw ArgumentError('Valid invoice, amount and payment method required.');
    }
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'sales',
        columns: ['id', 'customer_id', 'total', 'paid', 'remaining'],
        where: 'id = ?',
        whereArgs: [saleId],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Invoice not found.');

      final sale = rows.first;
      final customerId = (sale['customer_id'] as num?)?.toInt();
      if (customerId == null) throw StateError('Invoice customer not found.');
      if (customerId != expectedCustomerId) {
        throw StateError('Selected customer aur invoice match nahi karte.');
      }

      final remaining = (sale['remaining'] as num?)?.toDouble() ?? 0;
      if (amount > remaining + 0.000001) {
        throw ArgumentError('Recovery amount remaining balance se zyada hai.');
      }

      final reference = referenceNumber?.trim();
      if (reference != null && reference.isNotEmpty) {
        final duplicate = await txn.query(
          'payments',
          columns: ['id'],
          where: 'payment_reference = ?',
          whereArgs: [reference],
          limit: 1,
        );
        if (duplicate.isNotEmpty) {
          throw StateError('Ye transaction reference pehle use ho chuka hai.');
        }
      }

      final newPaid = ((sale['paid'] as num?)?.toDouble() ?? 0) + amount;
      final newRemaining = (remaining - amount).clamp(0.0, double.infinity);

      await txn.update(
        'sales',
        {
          'paid': newPaid,
          'remaining': newRemaining,
          'payment_status': newRemaining <= 0.000001 ? 'Paid' : 'Partial',
        },
        where: 'id = ?',
        whereArgs: [saleId],
      );

      return txn.insert('payments', {
        'customer_id': customerId,
        'sale_id': saleId,
        'amount': amount,
        'payment_type': 'Udhaar Recovery',
        'payment_method': paymentMethod.trim(),
        'payment_date': (paymentDate ?? DateTime.now()).toIso8601String(),
        'note': note?.trim(),
        'payment_reference': reference,
      });
    });
  }

  Future<int> recordSupplierUdhaarPayment({
    required int supplierId,
    required double amount,
    required String paymentMethod,
    String? referenceNumber,
    String? note,
  }) async {
    if (supplierId <= 0 ||
        !amount.isFinite ||
        amount <= 0 ||
        paymentMethod.trim().isEmpty) {
      throw ArgumentError(
          'Valid supplier, amount and payment method required.');
    }
    final db = await database;
    return db.transaction((txn) async {
      final suppliers = await txn.query('suppliers',
          where: 'id = ?', whereArgs: [supplierId], limit: 1);
      if (suppliers.isEmpty) throw StateError('Supplier not found.');
      final balance = (suppliers.first['balance'] as num?)?.toDouble() ?? 0;
      if (amount > balance + 0.000001) {
        throw ArgumentError(
            'Payment cannot exceed the supplier outstanding balance.');
      }
      var left = amount;
      final purchases = await txn.query('purchases',
          columns: ['id', 'paid', 'remaining'],
          where: 'supplier_id = ? AND remaining > 0',
          whereArgs: [supplierId],
          orderBy: 'purchase_date ASC, id ASC');
      for (final purchase in purchases) {
        if (left <= 0) break;
        final remaining = (purchase['remaining'] as num?)?.toDouble() ?? 0;
        final paidNow = math.min(left, remaining).toDouble();
        await txn.update(
            'purchases',
            {
              'paid': ((purchase['paid'] as num?)?.toDouble() ?? 0) + paidNow,
              'remaining': remaining - paidNow,
            },
            where: 'id = ?',
            whereArgs: [purchase['id']]);
        left -= paidNow;
      }
      await txn.update('suppliers', {'balance': math.max(0, balance - amount)},
          where: 'id = ?', whereArgs: [supplierId]);
      return txn.insert('supplier_payments', {
        'supplier_id': supplierId,
        'amount': amount,
        'payment_method': paymentMethod.trim(),
        'payment_date': _financialDateTime(),
        'reference_number': referenceNumber?.trim(),
        'note': note?.trim(),
      });
    });
  }

  Future<List<Map<String, dynamic>>> getCustomerUdhaarAccounts({
    String query = '',
    int limit = 10,
    int offset = 0,
  }) async {
    final db = await database;
    final q = query.trim();
    return db.rawQuery(
      "SELECT c.*, "
      "COALESCE(c.opening_balance,0) + "
      "COALESCE((SELECT SUM(s.total) FROM sales s WHERE s.customer_id=c.id),0) AS total_udhaar, "
      "COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.customer_id=c.id),0) AS total_recovered, "
      "MAX(0, COALESCE(c.opening_balance,0) + "
      "COALESCE((SELECT SUM(s.total) FROM sales s WHERE s.customer_id=c.id),0) - "
      "COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.customer_id=c.id),0)) AS remaining_udhaar "
      "FROM customers c "
      "WHERE (? = '' OR c.name LIKE ? OR c.mobile LIKE ?) "
      "ORDER BY remaining_udhaar DESC, c.name COLLATE NOCASE ASC LIMIT ? OFFSET ?",
      [q, '%$q%', '%$q%', limit, offset],
    );
  }

  Future<List<Map<String, dynamic>>> getCustomerOutstandingInvoices({
    required int customerId,
    String query = '',
    int limit = 200,
  }) async {
    if (customerId <= 0) return [];
    final db = await database;
    final q = query.trim();

    return db.rawQuery(
      "SELECT s.id, s.bill_number, s.sale_date, s.total, s.paid, "
      "COALESCE(s.remaining, MAX(0, COALESCE(s.total,0)-COALESCE(s.paid,0))) AS remaining, "
      "s.payment_status, c.name AS customer_name, c.mobile AS customer_mobile "
      "FROM sales s "
      "LEFT JOIN customers c ON c.id = s.customer_id "
      "WHERE s.customer_id = ? "
      "AND COALESCE(s.remaining, MAX(0, COALESCE(s.total,0)-COALESCE(s.paid,0))) > 0 "
      "AND (? = '' OR s.bill_number LIKE ?) "
      "ORDER BY s.sale_date ASC, s.id ASC LIMIT ?",
      [customerId, q, '%$q%', limit],
    );
  }

  Future<List<Map<String, dynamic>>> getUdhaarSalesRecords({
    String query = '',
    String status = 'All',
    int limit = 200,
  }) async {
    final db = await database;
    final q = query.trim();
    final statusFilter = status.trim().toLowerCase();

    return db.rawQuery(
      "SELECT s.*, c.name AS customer_name, c.mobile AS customer_mobile, "
      "c.whatsapp AS customer_whatsapp, "
      "COALESCE(s.paid, 0) AS recovered_amount, "
      "MAX(0, COALESCE(s.total, 0) - COALESCE(s.paid, 0)) AS balance "
      "FROM sales s "
      "LEFT JOIN customers c ON c.id = s.customer_id "
      "WHERE (? = '' OR c.name LIKE ? OR c.mobile LIKE ? "
      "OR s.bill_number LIKE ?) "
      "AND (? = 'all' "
      "OR (? = 'unpaid' AND COALESCE(s.total,0) > COALESCE(s.paid,0) "
      "AND COALESCE(s.paid,0) <= 0) "
      "OR (? = 'partial' AND COALESCE(s.paid,0) > 0 "
      "AND COALESCE(s.paid,0) < COALESCE(s.total,0)) "
      "OR (? = 'paid' AND COALESCE(s.paid,0) >= COALESCE(s.total,0))) "
      "ORDER BY s.id DESC LIMIT ?",
      [
        q,
        '%$q%',
        '%$q%',
        '%$q%',
        statusFilter,
        statusFilter,
        statusFilter,
        statusFilter,
        limit,
      ],
    );
  }

  Future<List<Map<String, dynamic>>> getCustomerPurchaseItems(
      int customerId) async {
    final db = await database;
    return db.rawQuery(
      "SELECT s.sale_date, s.bill_number, si.product_name, si.quantity, "
      "si.unit, si.price, si.total FROM sales s "
      "JOIN sale_items si ON si.sale_id=s.id "
      "WHERE s.customer_id=? ORDER BY s.sale_date DESC, s.id DESC, si.id ASC",
      [customerId],
    );
  }

  Future<List<Map<String, dynamic>>> getCustomerPurchaseSummary(
      int customerId) async {
    final db = await database;
    return db.rawQuery(
      "SELECT si.product_id, si.product_name, si.unit, "
      "SUM(si.quantity) AS total_quantity, SUM(si.total) AS total_spent, "
      "MAX(s.sale_date) AS last_purchase_date "
      "FROM sales s JOIN sale_items si ON si.sale_id=s.id "
      "WHERE s.customer_id=? "
      "GROUP BY si.product_id, si.product_name, si.unit "
      "ORDER BY total_quantity DESC, si.product_name COLLATE NOCASE ASC",
      [customerId],
    );
  }

  Future<List<Map<String, dynamic>>> getCustomerNotPurchasedProducts(
      int customerId) async {
    final db = await database;
    return db.rawQuery(
      "SELECT p.id, p.name, p.category, p.sale_price FROM products p "
      "WHERE p.status='Active' AND NOT EXISTS ("
      "SELECT 1 FROM sales s JOIN sale_items si ON si.sale_id=s.id "
      "WHERE s.customer_id=? AND si.product_id=p.id) "
      "ORDER BY p.name COLLATE NOCASE ASC",
      [customerId],
    );
  }

  Future<List<Map<String, dynamic>>> getAllCustomerPaymentHistory(
      {int limit = 200}) async {
    final db = await database;
    return db.rawQuery(
      "SELECT p.*, c.name AS customer_name, c.mobile AS customer_mobile "
      "FROM payments p LEFT JOIN customers c ON c.id=p.customer_id "
      "WHERE p.customer_id IS NOT NULL ORDER BY p.payment_date DESC, p.id DESC LIMIT ?",
      [limit],
    );
  }

  Future<List<Map<String, dynamic>>> getCustomerPaymentHistory(
      int customerId) async {
    final db = await database;
    return db.query('payments',
        where: 'customer_id = ?',
        whereArgs: [customerId],
        orderBy: 'payment_date DESC, id DESC');
  }

  Future<List<Map<String, dynamic>>> getSupplierPaymentHistory(
      int supplierId) async {
    final db = await database;
    return db.query('supplier_payments',
        where: 'supplier_id = ?',
        whereArgs: [supplierId],
        orderBy: 'payment_date DESC, id DESC');
  }

  Future<void> setCustomerUdhaarDueDate(int customerId, String? dueDate) async {
    final db = await database;
    await db.update('customers', {'udhaar_due_date': dueDate},
        where: 'id = ?', whereArgs: [customerId]);
  }

  Future<void> setSupplierUdhaarDueDate(int supplierId, String? dueDate) async {
    final db = await database;
    await db.update('suppliers', {'udhaar_due_date': dueDate},
        where: 'id = ?', whereArgs: [supplierId]);
  }

  Future<Map<String, double>> getUdhaarOverview() async {
    final db = await database;
    final customer = await db.rawQuery(
        "SELECT COALESCE(SUM(MAX(0, COALESCE(c.opening_balance,0) + "
        "COALESCE((SELECT SUM(s.total) FROM sales s WHERE s.customer_id=c.id),0) - "
        "COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.customer_id=c.id),0))),0) AS total "
        "FROM customers c");
    final given = await db.rawQuery(
        "SELECT COALESCE(SUM(COALESCE(c.opening_balance,0) + "
        "COALESCE((SELECT SUM(s.total) FROM sales s WHERE s.customer_id=c.id),0)),0) AS total "
        "FROM customers c");
    final recovered = await db
        .rawQuery("SELECT COALESCE(SUM(amount),0) AS total FROM payments "
            "WHERE customer_id IS NOT NULL");
    final supplier = await db.rawQuery(
        "SELECT COALESCE(SUM(balance),0) AS total FROM suppliers WHERE balance > 0");
    final supplierPaid = await db.rawQuery(
        "SELECT COALESCE(SUM(amount),0) AS total FROM supplier_payments");
    final today = DateTime.now()
        .toUtc()
        .add(const Duration(hours: 5))
        .toIso8601String()
        .substring(0, 10);
    final customerOverdue = await db.rawQuery(
        "SELECT COALESCE(SUM(MAX(0, COALESCE(c.opening_balance,0) + "
        "COALESCE((SELECT SUM(s.total) FROM sales s WHERE s.customer_id=c.id),0) - "
        "COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.customer_id=c.id),0))),0) AS total "
        "FROM customers c WHERE c.udhaar_due_date IS NOT NULL AND c.udhaar_due_date < ?",
        [today]);
    final customerUpcoming = await db.rawQuery(
        "SELECT COALESCE(SUM(MAX(0, COALESCE(c.opening_balance,0) + "
        "COALESCE((SELECT SUM(s.total) FROM sales s WHERE s.customer_id=c.id),0) - "
        "COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.customer_id=c.id),0))),0) AS total "
        "FROM customers c WHERE c.udhaar_due_date IS NOT NULL AND c.udhaar_due_date >= ?",
        [today]);
    final supplierOverdue = await db.rawQuery(
        "SELECT COALESCE(SUM(balance),0) AS total FROM suppliers "
        "WHERE balance > 0 AND udhaar_due_date IS NOT NULL AND udhaar_due_date < ?",
        [today]);
    final supplierUpcoming = await db.rawQuery(
        "SELECT COALESCE(SUM(balance),0) AS total FROM suppliers "
        "WHERE balance > 0 AND udhaar_due_date IS NOT NULL AND udhaar_due_date >= ?",
        [today]);
    double v(List<Map<String, Object?>> rows) =>
        (rows.first['total'] as num?)?.toDouble() ?? 0;
    return {
      'customerGiven': v(given),
      'customerRecovered': v(recovered),
      'customerRemaining': v(customer),
      'supplierPayable': v(supplier),
      'supplierPaid': v(supplierPaid),
      'customerOverdue': v(customerOverdue),
      'customerUpcoming': v(customerUpcoming),
      'supplierOverdue': v(supplierOverdue),
      'supplierUpcoming': v(supplierUpcoming),
    };
  }

  Future<Map<String, double>> getLedgerFinancialOverview() async {
    final db = await database;

    final cashReceivedRows = await db.rawQuery(
      "SELECT COALESCE(SUM(amount), 0) AS total FROM payments "
      "WHERE LOWER(TRIM(COALESCE(payment_method, ''))) = 'cash'",
    );

    final cashOutRows = await db.rawQuery(
      "SELECT ("
      "SELECT COALESCE(SUM(CASE "
      "WHEN COALESCE(paid_amount, 0) > 0 THEN paid_amount "
      "WHEN LOWER(TRIM(COALESCE(payment_status, ''))) = 'paid' THEN amount "
      "ELSE 0 END), 0) FROM expenses "
      "WHERE LOWER(TRIM(COALESCE(payment_method, ''))) = 'cash'"
      ") + (SELECT COALESCE(SUM(amount),0) FROM supplier_payments "
      "WHERE LOWER(TRIM(COALESCE(payment_method, ''))) = 'cash') AS total",
    );

    final customerRows = await db.rawQuery(
      "SELECT COALESCE(SUM(CASE WHEN customer_balance > 0 "
      "THEN customer_balance ELSE 0 END), 0) AS total FROM ("
      "SELECT c.id, COALESCE(c.opening_balance, 0) "
      "+ COALESCE((SELECT SUM(s.total) FROM sales s "
      "WHERE s.customer_id = c.id), 0) "
      "- COALESCE((SELECT SUM(p.amount) FROM payments p "
      "WHERE p.customer_id = c.id), 0) AS customer_balance "
      "FROM customers c)",
    );

    final supplierRows = await db.rawQuery(
      "SELECT COALESCE(SUM(CASE WHEN balance > 0 "
      "THEN balance ELSE 0 END), 0) AS total FROM suppliers",
    );

    double value(List<Map<String, Object?>> rows) =>
        (rows.first['total'] as num?)?.toDouble() ?? 0.0;

    return {
      'cashReceived': value(cashReceivedRows),
      'cashOut': value(cashOutRows),
      'customerReceivable': value(customerRows),
      'supplierPayable': value(supplierRows),
    };
  }

  Future<Map<String, dynamic>> getDashboardSummary({
    String period = 'Today',
  }) async {
    final db = await database;
    final now = DateTime.now();

    final DateTime start;
    switch (period) {
      case 'Weekly':
        start = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: now.weekday - 1));
        break;
      case 'Monthly':
        start = DateTime(now.year, now.month);
        break;
      case 'Year':
        start = DateTime(now.year);
        break;
      case 'All Time':
        start = DateTime(2000);
        break;
      default:
        start = DateTime(now.year, now.month, now.day);
    }

    final from = start.toIso8601String();
    final to = now.add(const Duration(days: 1)).toIso8601String();

    final sales = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total), 0) AS total,
        COALESCE(SUM(paid), 0) AS paid,
        COALESCE(SUM(remaining), 0) AS remaining
      FROM sales
      WHERE sale_date >= ? AND sale_date < ?
    ''',
      [from, to],
    );

    final expenses = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) AS total
      FROM expenses
      WHERE expense_date >= ? AND expense_date < ?
    ''',
      [from, to],
    );

    final purchaseRows = await db.rawQuery(
      'SELECT COALESCE(SUM(total), 0) AS total FROM purchases WHERE purchase_date >= ? AND purchase_date < ?',
      [from, to],
    );
    final purchaseTotal = (purchaseRows.first['total'] as num).toDouble();

    final customers = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM customers'),
        ) ??
        0;

    final products = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM products'),
        ) ??
        0;

    final stock = await db.rawQuery('''
      SELECT
        COALESCE(SUM(quantity * purchase_price), 0) AS value,
        COALESCE(SUM(CASE WHEN quantity <= min_stock AND quantity > 0 THEN 1 ELSE 0 END), 0) AS low,
        COALESCE(SUM(CASE WHEN quantity <= 0 THEN 1 ELSE 0 END), 0) AS empty
      FROM products
    ''');

    final totalSales = (sales.first['total'] as num).toDouble();
    final paid = (sales.first['paid'] as num).toDouble();
    final remaining = (sales.first['remaining'] as num).toDouble();
    final expenseTotal = (expenses.first['total'] as num).toDouble();
    final costResult = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(quantity * cost_price), 0) AS total
      FROM sale_items
      WHERE sale_id IN (SELECT id FROM sales WHERE sale_date >= ? AND sale_date < ?)
    ''',
      [from, to],
    );
    final costTotal = (costResult.first['total'] as num).toDouble();

    return {
      'purchases': purchaseTotal,
      'sales': totalSales,
      'paid': paid,
      'remaining': remaining,
      'expenses': expenseTotal,
      'profit': totalSales - costTotal - expenseTotal,
      'customers': customers,
      'products': products,
      'stockValue': (stock.first['value'] as num).toDouble(),
      'lowStock': stock.first['low'],
      'outOfStock': stock.first['empty'],
    };
  }

  // Save a record for any business module.
  Future<int> saveModuleRecord({
    required String moduleKey,
    required String title,
    Map<String, dynamic> formData = const {},
    num amount = 0,
    String status = 'Saved',
    String? recordDate,
  }) async {
    if (moduleKey.trim().isEmpty || title.trim().isEmpty) {
      throw ArgumentError('Module name aur title zaroori hain.');
    }
    if (!amount.isFinite) {
      throw ArgumentError('Amount valid number hona chahiye.');
    }

    final db = await database;
    final now = DateTime.now().toIso8601String();

    return db.insert('module_records', {
      'module_key': moduleKey.trim(),
      'title': title.trim(),
      'form_data': jsonEncode(formData),
      'amount': amount,
      'status': status,
      'record_date': recordDate ?? now,
      'created_at': now,
      'updated_at': now,
    });
  }

  // Update an existing module record.
  Future<int> updateModuleRecord({
    required int id,
    required String moduleKey,
    required String title,
    Map<String, dynamic> formData = const {},
    num amount = 0,
    String status = 'Saved',
    String? recordDate,
  }) async {
    if (moduleKey.trim().isEmpty || title.trim().isEmpty) {
      throw ArgumentError('Module name aur title zaroori hain.');
    }
    if (!amount.isFinite) {
      throw ArgumentError('Amount valid number hona chahiye.');
    }

    final db = await database;
    return db.update(
      'module_records',
      {
        'title': title.trim(),
        'form_data': jsonEncode(formData),
        'amount': amount,
        'status': status,
        'record_date': recordDate ?? DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND module_key = ?',
      whereArgs: [id, moduleKey],
    );
  }

  // Get all records belonging to one module.
  Future<List<Map<String, dynamic>>> getModuleRecords(String moduleKey) async {
    final db = await database;
    return db.query(
      'module_records',
      where: 'module_key = ?',
      whereArgs: [moduleKey],
      orderBy: 'record_date DESC, id DESC',
    );
  }

  // Get one record by its ID.
  Future<Map<String, dynamic>?> getModuleRecord(int id) async {
    final db = await database;
    final rows = await db.query(
      'module_records',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  // Delete a module record.
  Future<int> deleteModuleRecord(int id) async {
    final db = await database;
    return db.delete('module_records', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> addSupplier({
    required String name,
    String? mobile,
    String? address,
    double balance = 0,
    String? companyName,
    String? whatsapp,
    String? email,
    String? cnicNtn,
    String? city,
    String? country,
    String? contactPerson,
    String? supplierCategory,
    double creditLimit = 0,
    String? paymentTerms,
    String? bankName,
    String? bankAccount,
    String? bankIban,
    String status = 'Active',
    String? notes,
    String? photoPath,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError('Supplier name is required.');
    }
    if (!balance.isFinite || balance < 0) {
      throw ArgumentError('Enter a valid opening balance.');
    }
    if (!creditLimit.isFinite || creditLimit < 0) {
      throw ArgumentError('Enter a valid credit limit.');
    }

    String? clean(String? value) => value?.trim();

    final db = await database;
    return db.insert('suppliers', {
      'name': cleanName,
      'mobile': clean(mobile),
      'address': clean(address),
      'balance': balance,
      'company_name': clean(companyName),
      'whatsapp': clean(whatsapp),
      'email': clean(email),
      'cnic_ntn': clean(cnicNtn),
      'city': clean(city),
      'country': clean(country),
      'contact_person': clean(contactPerson),
      'supplier_category': clean(supplierCategory),
      'credit_limit': creditLimit,
      'payment_terms': clean(paymentTerms),
      'bank_name': clean(bankName),
      'bank_account': clean(bankAccount),
      'bank_iban': clean(bankIban),
      'status': status.trim().isEmpty ? 'Active' : status.trim(),
      'notes': clean(notes),
      'photo_path': clean(photoPath),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getSuppliers({String query = ''}) async {
    final db = await database;
    final q = query.trim();
    return db.query(
      'suppliers',
      where: q.isEmpty
          ? null
          : 'name LIKE ? OR mobile LIKE ? OR company_name LIKE ? OR whatsapp LIKE ?',
      whereArgs: q.isEmpty ? null : ['%$q%', '%$q%', '%$q%', '%$q%'],
      orderBy: 'name COLLATE NOCASE ASC',
    );
  }

  Future<int> updateSupplier({
    required int id,
    required String name,
    String? mobile,
    String? address,
    double balance = 0,
    String? companyName,
    String? whatsapp,
    String? email,
    String? cnicNtn,
    String? city,
    String? country,
    String? contactPerson,
    String? supplierCategory,
    double creditLimit = 0,
    String? paymentTerms,
    String? bankName,
    String? bankAccount,
    String? bankIban,
    String status = 'Active',
    String? notes,
    String? photoPath,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError('Supplier name is required.');
    }
    if (!balance.isFinite || balance < 0) {
      throw ArgumentError('Enter a valid opening balance.');
    }
    if (!creditLimit.isFinite || creditLimit < 0) {
      throw ArgumentError('Enter a valid credit limit.');
    }

    String? clean(String? value) => value?.trim();

    final db = await database;
    return db.update(
      'suppliers',
      {
        'name': cleanName,
        'mobile': clean(mobile),
        'address': clean(address),
        'balance': balance,
        'company_name': clean(companyName),
        'whatsapp': clean(whatsapp),
        'email': clean(email),
        'cnic_ntn': clean(cnicNtn),
        'city': clean(city),
        'country': clean(country),
        'contact_person': clean(contactPerson),
        'supplier_category': clean(supplierCategory),
        'credit_limit': creditLimit,
        'payment_terms': clean(paymentTerms),
        'bank_name': clean(bankName),
        'bank_account': clean(bankAccount),
        'bank_iban': clean(bankIban),
        'status': status.trim().isEmpty ? 'Active' : status.trim(),
        'notes': clean(notes),
        'photo_path': clean(photoPath),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteSupplier(int id) async {
    final db = await database;
    return db.delete('suppliers', where: 'id = ?', whereArgs: [id]);
  }

  // Dedicated Expense database functions.
  Future<int> saveExpense({
    required String category,
    String? title,
    required double amount,
    required String expenseDate,
    String? description,
    String? paymentMethod,
    String? paidTo,
    String? referenceNumber,
    String? mainCategory,
    String? expenseTypeCategory,
    String? expenseType,
    String? paymentStatus,
    double? paidAmount,
    String? frequency,
    String? attachmentPath,
  }) async {
    if (category.trim().isEmpty) {
      throw ArgumentError('Expense category zaroori hai.');
    }
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Expense amount valid hona chahiye.');
    }

    final db = await database;
    return db.insert('expenses', {
      'category': category.trim(),
      'title': title?.trim(),
      'description': description?.trim(),
      'amount': amount,
      'payment_method': paymentMethod?.trim(),
      'expense_date': expenseDate,
      'paid_to': paidTo?.trim(),
      'reference_number': referenceNumber?.trim(),
      'main_category': mainCategory?.trim(),
      'expense_type_category': expenseTypeCategory?.trim(),
      'expense_type': expenseType?.trim(),
      'payment_status': paymentStatus?.trim() ?? 'Unpaid',
      'paid_amount': paidAmount ?? 0,
      'frequency': frequency?.trim(),
      'attachment_path': attachmentPath?.trim(),
    });
  }

  Future<int> updateExpense({
    required int id,
    required String category,
    String? title,
    required double amount,
    required String expenseDate,
    String? description,
    String? paymentMethod,
    String? paidTo,
    String? referenceNumber,
    String? mainCategory,
    String? expenseTypeCategory,
    String? expenseType,
    String? paymentStatus,
    double? paidAmount,
    String? frequency,
    String? attachmentPath,
  }) async {
    if (category.trim().isEmpty) {
      throw ArgumentError('Expense category zaroori hai.');
    }
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Expense amount valid hona chahiye.');
    }

    final db = await database;
    return db.update(
      'expenses',
      {
        'category': category.trim(),
        'title': title?.trim(),
        'description': description?.trim(),
        'amount': amount,
        'payment_method': paymentMethod?.trim(),
        'expense_date': expenseDate,
        'paid_to': paidTo?.trim(),
        'reference_number': referenceNumber?.trim(),
        'main_category': mainCategory?.trim(),
        'expense_type_category': expenseTypeCategory?.trim(),
        'expense_type': expenseType?.trim(),
        'payment_status': paymentStatus?.trim() ?? 'Unpaid',
        'paid_amount': paidAmount ?? 0,
        'frequency': frequency?.trim(),
        'attachment_path': attachmentPath?.trim(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getExpenses({
    String query = '',
    String? fromDate,
    String? toDate,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];
    final q = query.trim();

    if (q.isNotEmpty) {
      conditions.add(
        '(title LIKE ? OR category LIKE ? OR main_category LIKE ? OR expense_type_category LIKE ? OR expense_type LIKE ? OR description LIKE ? OR paid_to LIKE ? OR reference_number LIKE ?)',
      );
      for (var i = 0; i < 8; i++) {
        args.add('%$q%');
      }
    }
    if (fromDate != null && fromDate.isNotEmpty) {
      conditions.add('expense_date >= ?');
      args.add(fromDate);
    }
    if (toDate != null && toDate.isNotEmpty) {
      conditions.add('expense_date <= ?');
      args.add(toDate);
    }

    return db.query(
      'expenses',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'expense_date DESC, id DESC',
    );
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getCustomerLedger(int customerId) async {
    if (customerId <= 0) throw ArgumentError("Invalid customer ID");
    final db = await database;
    final customers = await db.query(
      'customers',
      where: 'id = ?',
      whereArgs: [customerId],
      limit: 1,
    );
    if (customers.isEmpty) throw StateError("Customer not found");
    final customer = customers.first;
    final opening = (customer["opening_balance"] as num?)?.toDouble() ?? 0.0;
    final rows = await db.rawQuery(
      "SELECT * FROM (SELECT id, sale_date AS transaction_date, bill_number AS reference, 'Sale' AS transaction_type, 'Debit' AS entry_type, total AS amount, notes AS note FROM sales WHERE customer_id = ? UNION ALL SELECT p.id, p.payment_date AS transaction_date, COALESCE(s.bill_number, p.payment_type) AS reference, p.payment_type AS transaction_type, 'Credit' AS entry_type, p.amount AS amount, p.note AS note FROM payments p LEFT JOIN sales s ON s.id = p.sale_id WHERE p.customer_id = ?) AS ledger_entries ORDER BY transaction_date ASC, CASE WHEN entry_type = 'Debit' THEN 0 ELSE 1 END ASC, id ASC",
      [customerId, customerId],
    );
    final ledger = <Map<String, dynamic>>[];
    double balance = opening;
    if (opening != 0) {
      ledger.add({
        "id": 0,
        "transaction_date": customer["created_at"],
        "reference": "Opening Balance",
        "transaction_type": "Opening Balance",
        "entry_type": opening > 0 ? "Debit" : "Credit",
        "amount": opening.abs(),
        "note": "Customer opening balance",
        "running_balance": balance,
      });
    }
    for (final row in rows) {
      final amount = (row["amount"] as num?)?.toDouble() ?? 0.0;
      if (row["entry_type"] == "Debit") {
        balance += amount;
      } else {
        balance -= amount;
      }
      ledger.add({...row, "amount": amount, "running_balance": balance});
    }
    return ledger;
  }

  Future<void> _createStaffTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_employee_profiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        full_name TEXT NOT NULL,
        mobile TEXT,
        email TEXT,
        photo_path TEXT,
        documents_json TEXT,
        profile_json TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'Active',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_staff_employee_profiles_owner
      ON staff_employee_profiles(owner_id, full_name)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        staff_id TEXT NOT NULL,
        staff_name TEXT NOT NULL,
        cnic TEXT,
        email TEXT,
        mobile TEXT,
        username TEXT,
        staff_employee_id INTEGER,
        designation TEXT NOT NULL,
        system_role TEXT NOT NULL,
        pin_salt TEXT NOT NULL,
        pin_hash TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'Active',
        status_reason TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (owner_id) REFERENCES owner_accounts(id)
          ON DELETE CASCADE,
        UNIQUE(owner_id, staff_id)
      )
    ''');

    final staffColumns = await db.rawQuery('PRAGMA table_info(staff_accounts)');
    final staffColumnNames = staffColumns.map((c) => c['name']).toSet();
    if (!staffColumnNames.contains('username')) {
      await db.execute('ALTER TABLE staff_accounts ADD COLUMN username TEXT');
    }

    if (!staffColumnNames.contains('staff_employee_id')) {
      await db.execute(
          'ALTER TABLE staff_accounts ADD COLUMN staff_employee_id INTEGER');
    }

    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_staff_username_owner
      ON staff_accounts(owner_id, username COLLATE NOCASE)
      WHERE username IS NOT NULL AND TRIM(username) <> ''
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_staff_email_owner
      ON staff_accounts(owner_id, email COLLATE NOCASE)
      WHERE email IS NOT NULL AND TRIM(email) <> ''
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_staff_mobile_owner
      ON staff_accounts(owner_id, mobile)
      WHERE mobile IS NOT NULL AND TRIM(mobile) <> ''
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_staff_search
      ON staff_accounts(owner_id, staff_name, cnic, staff_id)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_account_permissions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        staff_account_id INTEGER NOT NULL,
        module_key TEXT NOT NULL,
        allowed INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (staff_account_id) REFERENCES staff_accounts(id)
          ON DELETE CASCADE,
        UNIQUE(staff_account_id, module_key)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_account_audit (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        staff_account_id INTEGER NOT NULL,
        actor_owner_id INTEGER NOT NULL,
        action TEXT NOT NULL,
        old_status TEXT,
        new_status TEXT,
        reason TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (staff_account_id) REFERENCES staff_accounts(id)
          ON DELETE CASCADE,
        FOREIGN KEY (actor_owner_id) REFERENCES owner_accounts(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_security_audit (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        staff_account_id INTEGER,
        staff_id_snapshot TEXT,
        staff_name_snapshot TEXT,
        event_type TEXT NOT NULL,
        details TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_staff_security_audit_owner_date
      ON staff_security_audit(owner_id, created_at)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_employee_attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        employee_id INTEGER NOT NULL,
        staff_id_snapshot TEXT NOT NULL,
        staff_name_snapshot TEXT NOT NULL,
        attendance_date TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'Present',
        check_in_at TEXT,
        check_out_at TEXT,
        working_minutes INTEGER NOT NULL DEFAULT 0,
        late_minutes INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        source TEXT NOT NULL DEFAULT 'Manual',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(owner_id, employee_id, attendance_date)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_staff_employee_attendance_owner_date
      ON staff_employee_attendance(owner_id, attendance_date)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_staff_employee_attendance_employee_date
      ON staff_employee_attendance(owner_id, employee_id, attendance_date)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        staff_account_id INTEGER NOT NULL,
        staff_id_snapshot TEXT NOT NULL,
        staff_name_snapshot TEXT NOT NULL,
        attendance_date TEXT NOT NULL,
        check_in_at TEXT NOT NULL,
        check_out_at TEXT,
        session_count INTEGER NOT NULL DEFAULT 1,
        UNIQUE(owner_id, staff_account_id, attendance_date)
      )
    ''');

    for (final table in ['staff_security_audit', 'staff_account_audit']) {
      for (final operation in ['UPDATE', 'DELETE']) {
        final suffix = operation.toLowerCase();
        await db.execute('''
          CREATE TRIGGER IF NOT EXISTS protect_${table}_$suffix
          BEFORE $operation ON $table
          BEGIN
            SELECT RAISE(ABORT, 'Staff audit records are immutable');
          END
        ''');
      }
    }

    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_login_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        staff_account_id INTEGER NOT NULL,
        staff_id_snapshot TEXT NOT NULL,
        staff_name_snapshot TEXT NOT NULL,
        attendance_id INTEGER NOT NULL,
        login_at TEXT NOT NULL,
        logout_at TEXT,
        session_status TEXT NOT NULL DEFAULT 'ACTIVE'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_shift_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        employee_id INTEGER,
        staff_account_id INTEGER,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(owner_id, employee_id),
        UNIQUE(owner_id, staff_account_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_employee_status_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        employee_id INTEGER NOT NULL,
        old_status TEXT,
        new_status TEXT,
        effective_date TEXT,
        reason TEXT,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_staff_employee_status_history
      ON staff_employee_status_history(owner_id, employee_id, created_at)
    ''');

    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS trg_staff_employee_status_insert
      AFTER INSERT ON staff_employee_profiles
      BEGIN
        INSERT INTO staff_employee_status_history
          (owner_id, employee_id, old_status, new_status, effective_date, reason)
        VALUES (
          NEW.owner_id, NEW.id, NULL,
          json_extract(NEW.profile_json, '\$."Employee Status"'),
          json_extract(NEW.profile_json, '\$."Employee Effective Date"'),
          json_extract(NEW.profile_json, '\$."Employee Status Remarks"')
        );
      END
    ''');

    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS trg_staff_employee_status_update
      AFTER UPDATE OF profile_json ON staff_employee_profiles
      WHEN COALESCE(json_extract(OLD.profile_json, '\$."Employee Status"'), '')
        != COALESCE(json_extract(NEW.profile_json, '\$."Employee Status"'), '')
      BEGIN
        INSERT INTO staff_employee_status_history
          (owner_id, employee_id, old_status, new_status, effective_date, reason)
        VALUES (
          NEW.owner_id, NEW.id,
          json_extract(OLD.profile_json, '\$."Employee Status"'),
          json_extract(NEW.profile_json, '\$."Employee Status"'),
          json_extract(NEW.profile_json, '\$."Employee Effective Date"'),
          json_extract(NEW.profile_json, '\$."Employee Status Remarks"')
        );
      END
    ''');
    await db.execute(
        "CREATE TABLE IF NOT EXISTS staff_holiday_calendar (id INTEGER PRIMARY KEY AUTOINCREMENT, owner_id INTEGER NOT NULL, holiday_date TEXT NOT NULL, holiday_name TEXT NOT NULL, category TEXT NOT NULL, day_type TEXT NOT NULL, applies_to TEXT NOT NULL, employee_id INTEGER, notes TEXT, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)");
    await db.execute(
        "CREATE INDEX IF NOT EXISTS idx_staff_holiday_owner_date ON staff_holiday_calendar(owner_id, holiday_date)");
    await db.execute(
        "CREATE TABLE IF NOT EXISTS staff_weekly_off_settings (id INTEGER PRIMARY KEY AUTOINCREMENT, owner_id INTEGER NOT NULL, employee_id INTEGER, day_of_week INTEGER NOT NULL, is_off INTEGER NOT NULL DEFAULT 1, updated_at TEXT NOT NULL)");
    await db.execute(
        "CREATE INDEX IF NOT EXISTS idx_staff_weekly_off_owner ON staff_weekly_off_settings(owner_id, employee_id, day_of_week)");

    await db.execute("""
      CREATE TABLE IF NOT EXISTS staff_leave_policies (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        leave_type TEXT NOT NULL,
        allowed_days REAL NOT NULL DEFAULT 0,
        is_paid INTEGER NOT NULL DEFAULT 1,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(owner_id, leave_type)
      )
    """);
    await db.execute("""
      CREATE TABLE IF NOT EXISTS staff_employee_leave_balances (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        employee_id INTEGER NOT NULL,
        leave_type TEXT NOT NULL,
        total_allowed_days REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(owner_id, employee_id, leave_type)
      )
    """);
    await db.execute("""
      CREATE TABLE IF NOT EXISTS staff_leave_requests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        employee_id INTEGER NOT NULL,
        staff_id_snapshot TEXT NOT NULL,
        staff_name_snapshot TEXT NOT NULL,
        leave_type TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        total_days REAL NOT NULL,
        is_paid INTEGER NOT NULL DEFAULT 1,
        reason TEXT,
        medical_document_path TEXT,
        status TEXT NOT NULL DEFAULT 'Pending',
        decision_note TEXT,
        decided_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    """);
    await db.execute("""
      CREATE INDEX IF NOT EXISTS idx_staff_leave_requests_employee_dates
      ON staff_leave_requests(owner_id, employee_id, start_date, end_date)
    """);
    await db.execute("""
      CREATE TABLE IF NOT EXISTS staff_leave_adjustments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        employee_id INTEGER NOT NULL,
        leave_type TEXT NOT NULL,
        adjustment_days REAL NOT NULL,
        reason TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    """);
    await db.execute("""
      CREATE TABLE IF NOT EXISTS staff_leave_policy_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        leave_type TEXT NOT NULL,
        old_allowed_days REAL,
        new_allowed_days REAL NOT NULL,
        old_is_paid INTEGER,
        new_is_paid INTEGER NOT NULL,
        changed_at TEXT NOT NULL
      )
    """);
  }

  Future<List<Map<String, Object?>>> getStaffLeavePolicies(int ownerId) async {
    final db = await database;
    return db.query(
      'staff_leave_policies',
      where: 'owner_id = ? AND is_active = 1',
      whereArgs: [ownerId],
      orderBy: 'leave_type COLLATE NOCASE',
    );
  }

  Future<int> saveStaffLeavePolicy({
    required int ownerId,
    required String leaveType,
    required double allowedDays,
    required bool isPaid,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    return db.transaction((txn) async {
      final old = await txn.query(
        'staff_leave_policies',
        where: 'owner_id = ? AND leave_type = ?',
        whereArgs: [ownerId, leaveType],
        limit: 1,
      );
      final oldRow = old.isEmpty ? null : old.first;
      final values = <String, Object?>{
        'owner_id': ownerId,
        'leave_type': leaveType,
        'allowed_days': allowedDays,
        'is_paid': isPaid ? 1 : 0,
        'is_active': 1,
        'updated_at': now,
      };
      if (oldRow == null) {
        return txn.insert('staff_leave_policies', {
          ...values,
          'created_at': now,
        });
      }
      await txn.insert('staff_leave_policy_history', {
        'owner_id': ownerId,
        'leave_type': leaveType,
        'old_allowed_days': oldRow['allowed_days'],
        'new_allowed_days': allowedDays,
        'old_is_paid': oldRow['is_paid'],
        'new_is_paid': isPaid ? 1 : 0,
        'changed_at': now,
      });
      return txn.update(
        'staff_leave_policies',
        values,
        where: 'id = ? AND owner_id = ?',
        whereArgs: [oldRow['id'], ownerId],
      );
    });
  }

  Future<List<Map<String, Object?>>> getStaffEmployeeLeaveBalances({
    required int ownerId,
    int? employeeId,
  }) async {
    final db = await database;
    return db.query(
      'staff_employee_leave_balances',
      where: employeeId == null
          ? 'owner_id = ?'
          : 'owner_id = ? AND employee_id = ?',
      whereArgs: employeeId == null ? [ownerId] : [ownerId, employeeId],
      orderBy: 'employee_id, leave_type',
    );
  }

  Future<int> saveStaffEmployeeLeaveBalance({
    required int ownerId,
    required int employeeId,
    required String leaveType,
    required double totalAllowedDays,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    final existing = await db.query(
      'staff_employee_leave_balances',
      columns: ['id'],
      where: 'owner_id = ? AND employee_id = ? AND leave_type = ?',
      whereArgs: [ownerId, employeeId, leaveType],
      limit: 1,
    );
    final values = <String, Object?>{
      'owner_id': ownerId,
      'employee_id': employeeId,
      'leave_type': leaveType,
      'total_allowed_days': totalAllowedDays,
      'updated_at': now,
    };
    if (existing.isNotEmpty) {
      return db.update(
        'staff_employee_leave_balances',
        values,
        where: 'id = ? AND owner_id = ?',
        whereArgs: [existing.first['id'], ownerId],
      );
    }
    return db.insert('staff_employee_leave_balances', {
      ...values,
      'created_at': now,
    });
  }

  Future<int> createStaffLeaveRequest({
    required int ownerId,
    required int employeeId,
    required String staffId,
    required String staffName,
    required String leaveType,
    required String startDate,
    required String endDate,
    required double totalDays,
    required bool isPaid,
    String? reason,
    String? medicalDocumentPath,
  }) async {
    if (totalDays <= 0 || endDate.compareTo(startDate) < 0) {
      throw ArgumentError('Invalid leave dates or duration.');
    }
    final db = await database;
    final now = DateTime.now().toIso8601String();
    return db.insert('staff_leave_requests', {
      'owner_id': ownerId,
      'employee_id': employeeId,
      'staff_id_snapshot': staffId,
      'staff_name_snapshot': staffName,
      'leave_type': leaveType,
      'start_date': startDate,
      'end_date': endDate,
      'total_days': totalDays,
      'is_paid': isPaid ? 1 : 0,
      'reason': reason,
      'medical_document_path': medicalDocumentPath,
      'status': 'Pending',
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<List<Map<String, Object?>>> getStaffLeaveRequests({
    required int ownerId,
    int? employeeId,
    String? status,
  }) async {
    final db = await database;
    final conditions = <String>['owner_id = ?'];
    final args = <Object?>[ownerId];
    if (employeeId != null) {
      conditions.add('employee_id = ?');
      args.add(employeeId);
    }
    if (status != null && status.isNotEmpty) {
      conditions.add('status = ?');
      args.add(status);
    }
    return db.query(
      'staff_leave_requests',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'created_at DESC, id DESC',
    );
  }

  Future<int> reviewStaffLeaveRequest({
    required int ownerId,
    required int requestId,
    required bool approved,
    String? decisionNote,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    return db.update(
      'staff_leave_requests',
      {
        'status': approved ? 'Approved' : 'Rejected',
        'decision_note': decisionNote,
        'decided_at': now,
        'updated_at': now,
      },
      where: "id = ? AND owner_id = ? AND status = 'Pending'",
      whereArgs: [requestId, ownerId],
    );
  }

  Future<int> addStaffLeaveAdjustment({
    required int ownerId,
    required int employeeId,
    required String leaveType,
    required double adjustmentDays,
    required String reason,
  }) async {
    if (adjustmentDays == 0 || reason.trim().isEmpty) {
      throw ArgumentError('Adjustment amount and reason are required.');
    }
    final db = await database;
    return db.insert('staff_leave_adjustments', {
      'owner_id': ownerId,
      'employee_id': employeeId,
      'leave_type': leaveType,
      'adjustment_days': adjustmentDays,
      'reason': reason.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> getStaffLeaveHistory({
    required int ownerId,
    required int employeeId,
  }) async {
    final db = await database;
    return db.query(
      'staff_leave_requests',
      where: 'owner_id = ? AND employee_id = ?',
      whereArgs: [ownerId, employeeId],
      orderBy: 'created_at DESC',
    );
  }

  Future<int> createStaffEmployeeProfile({
    required int ownerId,
    required Map<String, dynamic> profile,
  }) async {
    final name = (profile['Full Name'] ?? '').toString().trim();
    if (name.isEmpty) {
      throw ArgumentError('Staff name is required.');
    }

    final db = await database;
    final now = DateTime.now().toIso8601String();

    return db.transaction((txn) async {
      final savedProfile = Map<String, dynamic>.from(profile);
      final existingId = savedProfile['Staff ID']?.toString().trim() ?? '';
      if (existingId.isEmpty) {
        savedProfile['Staff ID'] = await _generateStaffId(txn, ownerId);
      }
      final documents = savedProfile['documents'] ?? {};
      final photoPath = savedProfile['photo_path']?.toString();

      return txn.insert('staff_employee_profiles', {
        'owner_id': ownerId,
        'full_name': name,
        'mobile': savedProfile['Mobile Number']?.toString(),
        'email': savedProfile['Email Address']?.toString(),
        'photo_path': photoPath,
        'documents_json': jsonEncode(documents),
        'profile_json': jsonEncode(savedProfile),
        'status': (savedProfile['Employee Status'] ?? 'Active').toString(),
        'created_at': now,
        'updated_at': now,
      });
    });
  }

  Future<List<Map<String, dynamic>>> getStaffEmployeeProfiles(
    int ownerId, {
    String search = '',
  }) async {
    final db = await database;
    final term = search.trim();
    return db.query(
      'staff_employee_profiles',
      where: term.isEmpty
          ? 'owner_id = ?'
          : 'owner_id = ? AND (full_name LIKE ? OR mobile LIKE ? OR email LIKE ? OR profile_json LIKE ?)',
      whereArgs: term.isEmpty
          ? [ownerId]
          : [ownerId, '%$term%', '%$term%', '%$term%', '%$term%'],
      orderBy: 'full_name COLLATE NOCASE ASC',
    );
  }

  Future<Map<String, dynamic>?> getStaffEmployeeProfile(
    int ownerId,
    int employeeId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'staff_employee_profiles',
      where: 'owner_id = ? AND id = ?',
      whereArgs: [ownerId, employeeId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> updateStaffEmployeeProfile({
    required int ownerId,
    required int employeeId,
    required Map<String, dynamic> profile,
  }) async {
    final name = (profile['Full Name'] ?? '').toString().trim();
    if (name.isEmpty) throw ArgumentError('Staff name is required.');
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'staff_employee_profiles',
        columns: ['profile_json'],
        where: 'owner_id = ? AND id = ?',
        whereArgs: [ownerId, employeeId],
        limit: 1,
      );
      if (rows.isEmpty) return 0;

      final decoded =
          jsonDecode(rows.first['profile_json']?.toString() ?? '{}');
      final savedProfile = decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
      final updatedProfile = Map<String, dynamic>.from(profile);

      final permanentStaffId =
          savedProfile['Staff ID']?.toString().trim() ?? '';
      if (permanentStaffId.isNotEmpty) {
        updatedProfile['Staff ID'] = permanentStaffId;
      } else {
        final suppliedId = updatedProfile['Staff ID']?.toString().trim() ?? '';
        updatedProfile['Staff ID'] = suppliedId.isNotEmpty
            ? suppliedId
            : await _generateStaffId(txn, ownerId);
      }

      return txn.update(
        'staff_employee_profiles',
        {
          'full_name': name,
          'mobile': updatedProfile['Mobile Number']?.toString(),
          'email': updatedProfile['Email Address']?.toString(),
          'photo_path': updatedProfile['photo_path']?.toString(),
          'documents_json': jsonEncode(updatedProfile['documents'] ?? {}),
          'profile_json': jsonEncode(updatedProfile),
          'status': (updatedProfile['Employee Status'] ?? 'Active').toString(),
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'owner_id = ? AND id = ?',
        whereArgs: [ownerId, employeeId],
      );
    });
  }

  Future<int> updateStaffEmployeeStatus({
    required int ownerId,
    required int employeeId,
    required String status,
    required String effectiveDate,
    required String reason,
  }) async {
    const allowed = [
      'Active',
      'On Leave',
      'Probation',
      'Suspended',
      'Blocked',
      'Deactivated',
      'Resigned',
      'Terminated'
    ];
    if (!allowed.contains(status)) {
      throw ArgumentError('Invalid employee status.');
    }
    final row = await getStaffEmployeeProfile(ownerId, employeeId);
    if (row == null) return 0;
    final profile = Map<String, dynamic>.from(
      jsonDecode(row['profile_json'] as String) as Map,
    );
    profile['Employee Status'] = status;
    profile['Employee Effective Date'] = effectiveDate;
    profile['Employee Status Remarks'] = reason;
    return updateStaffEmployeeProfile(
      ownerId: ownerId,
      employeeId: employeeId,
      profile: profile,
    );
  }

  Future<List<Map<String, Object?>>> getStaffEmployeeStatusHistory(
    int ownerId,
    int employeeId,
  ) async {
    final db = await database;
    return db.query(
      'staff_employee_status_history',
      where: 'owner_id = ? AND employee_id = ?',
      whereArgs: [ownerId, employeeId],
      orderBy: 'created_at DESC, id DESC',
    );
  }

  Future<int> deleteStaffEmployeeProfile(int ownerId, int employeeId) async {
    final db = await database;
    return db.delete(
      'staff_employee_profiles',
      where: 'owner_id = ? AND id = ?',
      whereArgs: [ownerId, employeeId],
    );
  }

  static final Pbkdf2 _staffPinAlgorithm = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 120000,
    bits: 256,
  );

  Future<String> _hashStaffPin(String pin, List<int> salt) async {
    final key = await _staffPinAlgorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    return base64Encode(await key.extractBytes());
  }

  Future<String> _generateStaffId(DatabaseExecutor db, int ownerId) async {
    final random = math.Random.secure();
    for (var attempt = 0; attempt < 50; attempt++) {
      final code = List.generate(6, (_) => random.nextInt(10)).join();
      final staffId = 'ST$code';
      final accounts = await db.query(
        'staff_accounts',
        columns: ['id'],
        where: 'owner_id = ? AND staff_id = ?',
        whereArgs: [ownerId, staffId],
        limit: 1,
      );
      if (accounts.isNotEmpty) continue;
      final profiles = await db.query(
        'staff_employee_profiles',
        columns: ['id'],
        where:
            r'''owner_id = ? AND json_extract(profile_json, '$."Staff ID"') = ?''',
        whereArgs: [ownerId, staffId],
        limit: 1,
      );
      if (profiles.isEmpty) return staffId;
    }
    throw StateError('Could not generate unique Staff ID.');
  }

  Future<int> createStaffAccount({
    required int ownerId,
    required String staffName,
    String? cnic,
    String? email,
    String? mobile,
    String? username,
    required String designation,
    required String systemRole,
    required String pin,
    int? employeeProfileId,
    Map<String, bool> permissions = const {},
  }) async {
    final name = staffName.trim();
    final cleanEmail = email?.trim();
    final cleanMobile = mobile?.trim();
    final cleanUsername = username?.trim();
    final cleanCnic = cnic?.trim();

    if (name.isEmpty) throw ArgumentError('Staff name is required.');
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw ArgumentError('PIN must contain exactly 4 digits.');
    }
    if (designation.trim().isEmpty || systemRole.trim().isEmpty) {
      throw ArgumentError('Designation and system role are required.');
    }

    final db = await database;
    final random = math.Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final hash = await _hashStaffPin(pin, salt);
    final now = DateTime.now().toIso8601String();

    return db.transaction((txn) async {
      String? existingProfileStaffId;
      final owner = await txn.query(
        'owner_accounts',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [ownerId],
        limit: 1,
      );
      if (owner.isEmpty) throw StateError('Owner account not found.');

      if (employeeProfileId != null) {
        final employee = await txn.query(
          'staff_employee_profiles',
          columns: ['id', 'profile_json'],
          where: 'id = ? AND owner_id = ?',
          whereArgs: [employeeProfileId, ownerId],
          limit: 1,
        );
        if (employee.isEmpty) {
          throw StateError('Selected employee profile not found.');
        }
        final decodedProfile =
            jsonDecode(employee.first['profile_json']?.toString() ?? '{}');
        if (decodedProfile is Map) {
          final savedId = decodedProfile['Staff ID']?.toString().trim() ?? '';
          if (savedId.isNotEmpty) existingProfileStaffId = savedId;
        }
        final linked = await txn.query(
          'staff_accounts',
          columns: ['id'],
          where: 'staff_employee_id = ? AND owner_id = ?',
          whereArgs: [employeeProfileId, ownerId],
          limit: 1,
        );
        if (linked.isNotEmpty) {
          throw StateError('This employee already has a staff account.');
        }
      }

      final staffId =
          existingProfileStaffId ?? await _generateStaffId(txn, ownerId);
      final id = await txn.insert('staff_accounts', {
        'owner_id': ownerId,
        'staff_id': staffId,
        'staff_name': name,
        'cnic': cleanCnic?.isEmpty == true ? null : cleanCnic,
        'email': cleanEmail?.isEmpty == true ? null : cleanEmail,
        'mobile': cleanMobile?.isEmpty == true ? null : cleanMobile,
        'username': cleanUsername?.isEmpty == true ? null : cleanUsername,
        'staff_employee_id': employeeProfileId,
        'designation': designation.trim(),
        'system_role': systemRole.trim(),
        'pin_salt': base64Encode(salt),
        'pin_hash': hash,
        'status': 'Active',
        'created_at': now,
        'updated_at': now,
      });

      for (final entry in permissions.entries) {
        await txn.insert('staff_account_permissions', {
          'staff_account_id': id,
          'module_key': entry.key,
          'allowed': entry.value ? 1 : 0,
          'updated_at': now,
        });
      }

      await txn.insert('staff_account_audit', {
        'staff_account_id': id,
        'actor_owner_id': ownerId,
        'action': 'ACCOUNT_CREATED',
        'new_status': 'Active',
        'created_at': now,
      });

      if (employeeProfileId != null && existingProfileStaffId == null) {
        final employee = await txn.query(
          'staff_employee_profiles',
          columns: ['profile_json'],
          where: 'id = ? AND owner_id = ?',
          whereArgs: [employeeProfileId, ownerId],
          limit: 1,
        );
        final decoded =
            jsonDecode(employee.first['profile_json']?.toString() ?? '{}');
        final profile = decoded is Map
            ? Map<String, dynamic>.from(decoded)
            : <String, dynamic>{};
        profile['Staff ID'] = staffId;
        await txn.update(
          'staff_employee_profiles',
          {'profile_json': jsonEncode(profile), 'updated_at': now},
          where: 'id = ? AND owner_id = ?',
          whereArgs: [employeeProfileId, ownerId],
        );
      }

      return id;
    });
  }

  Future<void> updateStaffAccountStatus({
    required int ownerId,
    required int staffAccountId,
    required String newStatus,
    required String reason,
  }) async {
    const allowedStatuses = {
      'Active',
      'Suspended',
      'Blocked',
      'Deactivated',
      'Terminated',
    };
    final cleanReason = reason.trim();
    if (!allowedStatuses.contains(newStatus)) {
      throw ArgumentError('Invalid staff account status.');
    }
    if (cleanReason.isEmpty) {
      throw ArgumentError('Status change reason is required.');
    }

    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'staff_accounts',
        columns: ['status'],
        where: 'id = ? AND owner_id = ?',
        whereArgs: [staffAccountId, ownerId],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Staff account not found.');

      final oldStatus = rows.first['status']?.toString() ?? 'Active';
      if (oldStatus == newStatus) {
        throw StateError('Staff account already has this status.');
      }

      final now = DateTime.now().toIso8601String();
      await txn.update(
        'staff_accounts',
        {
          'status': newStatus,
          'status_reason': cleanReason,
          'updated_at': now,
        },
        where: 'id = ? AND owner_id = ?',
        whereArgs: [staffAccountId, ownerId],
      );

      await txn.insert('staff_account_audit', {
        'staff_account_id': staffAccountId,
        'actor_owner_id': ownerId,
        'action': 'ACCOUNT_STATUS_CHANGED',
        'old_status': oldStatus,
        'new_status': newStatus,
        'reason': cleanReason,
        'created_at': now,
      });
    });
  }

  Future<List<Map<String, Object?>>> getStaffSecurityAudit(int ownerId) async {
    final db = await database;
    return db.query(
      'staff_security_audit',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'created_at DESC, id DESC',
    );
  }

  Future<Map<String, int>> getStaffAuditProtectionSummary() async {
    final db = await database;
    final a = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM staff_account_audit',
    );
    final b = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM staff_security_audit',
    );
    final t = await db.rawQuery("""
      SELECT COUNT(*) AS total FROM sqlite_master
      WHERE type = 'trigger' AND name IN (
        'protect_staff_security_audit_update',
        'protect_staff_security_audit_delete',
        'protect_staff_account_audit_update',
        'protect_staff_account_audit_delete'
      )
    """);
    return {
      'account_records': (a.first['total'] as num).toInt(),
      'security_records': (b.first['total'] as num).toInt(),
      'protection_triggers': (t.first['total'] as num).toInt(),
    };
  }

  Future<List<Map<String, Object?>>> getStaffActivityLog(
    int ownerId,
  ) async {
    final db = await database;
    return db.rawQuery('''
      SELECT a.id, a.staff_account_id, a.actor_owner_id, a.action,
             a.old_status, a.new_status, a.reason, a.created_at,
             s.staff_id, s.staff_name
      FROM staff_account_audit a
      INNER JOIN staff_accounts s ON s.id = a.staff_account_id
      WHERE s.owner_id = ?
      ORDER BY a.created_at DESC, a.id DESC
    ''', [ownerId]);
  }

  Future<List<Map<String, Object?>>> searchStaffEmployees(
    int ownerId,
    String searchText,
  ) async {
    final query = searchText.trim();
    if (query.isEmpty) return [];
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT p.*, a.id AS account_id, a.staff_id AS staff_id, a.status AS account_status, a.designation AS account_designation
      FROM staff_employee_profiles p
      LEFT JOIN staff_accounts a
        ON a.staff_employee_id = p.id AND a.owner_id = p.owner_id
      WHERE p.owner_id = ?
        AND (p.full_name LIKE ? COLLATE NOCASE
          OR p.mobile LIKE ?
          OR p.email LIKE ? COLLATE NOCASE
          OR p.profile_json LIKE ? COLLATE NOCASE
          OR a.staff_id LIKE ? COLLATE NOCASE)
      ORDER BY p.full_name COLLATE NOCASE ASC
    ''', [ownerId, '%$query%', '%$query%', '%$query%', '%$query%', '%$query%']);

    return rows.map((row) {
      final decoded = jsonDecode(row['profile_json']?.toString() ?? '{}');
      final profile = decoded is Map ? decoded : <String, dynamic>{};
      return <String, Object?>{
        'id': row['id'],
        'account_id': row['account_id'],
        'staff_id': row['staff_id'],
        'account_status': row['account_status'] ?? 'No Account',
        'staff_name': row['full_name'] ?? profile['Full Name'] ?? '',
        'cnic': profile['CNIC Number'] ?? '',
        'email': row['email'] ?? profile['Email Address'] ?? '',
        'mobile': row['mobile'] ?? profile['Mobile Number'] ?? '',
        'designation':
            profile['Designation'] ?? row['account_designation'] ?? '',
        'department': profile['Department'] ?? '',
        'status': row['status'] ?? 'Active',
      };
    }).toList();
  }

  static final Pbkdf2 _ownerPasswordAlgorithm = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 120000,
    bits: 256,
  );

  Future<String> _hashOwnerPassword(
    String password,
    List<int> salt,
  ) async {
    final key = await _ownerPasswordAlgorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    return base64Encode(await key.extractBytes());
  }

  bool _constantTimeStringEquals(String a, String b) {
    final left = utf8.encode(a);
    final right = utf8.encode(b);
    var difference = left.length ^ right.length;
    final length = math.max(left.length, right.length);

    for (var i = 0; i < length; i++) {
      final x = i < left.length ? left[i] : 0;
      final y = i < right.length ? right[i] : 0;
      difference |= x ^ y;
    }
    return difference == 0;
  }

  Future<int> registerOwnerAccount({
    required String businessName,
    required String businessKind,
    required String businessType,
    required String ownerName,
    required String email,
    required String mobile,
    required String address,
    required String password,
  }) async {
    final db = await database;

    final emailMatch = await db.query(
      'owner_accounts',
      columns: ['id'],
      where: 'email = ? COLLATE NOCASE',
      whereArgs: [email.trim()],
      limit: 1,
    );
    if (emailMatch.isNotEmpty) {
      throw StateError('This email is already registered.');
    }

    final mobileMatch = await db.query(
      'owner_accounts',
      columns: ['id'],
      where: 'LOWER(TRIM(mobile)) = LOWER(TRIM(?))',
      whereArgs: [mobile.trim()],
      limit: 1,
    );
    if (mobileMatch.isNotEmpty) {
      throw StateError('This mobile number is already registered.');
    }

    final random = math.Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final passwordHash = await _hashOwnerPassword(password, salt);

    try {
      return await db.insert('owner_accounts', {
        'business_name': businessName.trim(),
        'business_kind': businessKind.trim(),
        'business_type': businessType.trim(),
        'owner_name': ownerName.trim(),
        'email': email.trim().toLowerCase(),
        'mobile': mobile.trim(),
        'address': address.trim(),
        'password_salt': base64Encode(salt),
        'password_hash': passwordHash,
        'status': 'Active',
        'created_at': DateTime.now().toIso8601String(),
      });
    } on DatabaseException catch (e) {
      final message = e.toString().toLowerCase();
      if (message.contains('owner_mobile_duplicate')) {
        throw StateError('This mobile number is already registered.');
      }
      if (message.contains('unique')) {
        throw StateError('This email is already registered.');
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getActiveStaffAccountById(
    int staffAccountId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'staff_accounts',
      where: 'id = ? AND status = ?',
      whereArgs: [staffAccountId, 'Active'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final account = Map<String, dynamic>.from(rows.first);
    account.remove('pin_salt');
    account.remove('pin_hash');
    return account;
  }

  Future<Map<String, dynamic>?> getActiveStaffAccountForSession({
    required int staffAccountId,
    required int sessionId,
  }) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT a.* FROM staff_accounts a '
      'INNER JOIN staff_login_sessions s '
      'ON s.staff_account_id = a.id '
      'WHERE a.id = ? AND a.status = ? '
      'AND s.id = ? AND s.session_status = ? LIMIT 1',
      [staffAccountId, 'Active', sessionId, 'ACTIVE'],
    );
    if (rows.isEmpty) return null;
    final account = Map<String, dynamic>.from(rows.first);
    account.remove('pin_salt');
    account.remove('pin_hash');
    return account;
  }

  Future<void> _recordFailedStaffLogin(String identifier) async {
    final login = identifier.trim();
    if (login.isEmpty) return;

    final db = await database;
    final rows = await db.query(
      'staff_accounts',
      where:
          "UPPER(TRIM(staff_id)) = UPPER(?) OR LOWER(TRIM(email)) = LOWER(?) OR TRIM(mobile) = ? OR LOWER(TRIM(username)) = LOWER(?) OR REPLACE(cnic, ' ', '') = REPLACE(?, ' ', '')",
      whereArgs: [login, login, login, login, login],
    );

    for (final row in rows) {
      await db.insert('staff_security_audit', {
        'owner_id': row['owner_id'],
        'staff_account_id': row['id'],
        'staff_id_snapshot': row['staff_id'],
        'staff_name_snapshot': row['staff_name'],
        'event_type': 'FAILED_LOGIN',
        'details': 'Incorrect login details or inactive account.',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<Map<String, dynamic>?> verifyStaffLogin({
    required String identifier,
    required String pin,
  }) async {
    final login = identifier.trim();
    if (login.isEmpty) return null;
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      await _recordFailedStaffLogin(login);
      return null;
    }
    final db = await database;
    final rows = await db.query(
      'staff_accounts',
      where:
          "status = ? AND (UPPER(TRIM(staff_id)) = UPPER(?) OR LOWER(TRIM(email)) = LOWER(?) OR TRIM(mobile) = ? OR LOWER(TRIM(username)) = LOWER(?) OR REPLACE(cnic, ' ', '') = REPLACE(?, ' ', ''))",
      whereArgs: ['Active', login, login, login, login, login],
    );
    Map<String, dynamic>? matchedAccount;
    for (final row in rows) {
      final account = Map<String, dynamic>.from(row);
      final salt = base64Decode(account['pin_salt'] as String);
      final enteredHash = await _hashStaffPin(pin, salt);
      if (_constantTimeStringEquals(
          enteredHash, account['pin_hash'] as String)) {
        if (matchedAccount != null) {
          await _recordFailedStaffLogin(login);
          return null;
        }
        matchedAccount = account;
      }
    }
    if (matchedAccount == null) {
      await _recordFailedStaffLogin(login);
      return null;
    }
    matchedAccount.remove('pin_salt');
    matchedAccount.remove('pin_hash');
    return matchedAccount;
  }

  Future<int> createStaffLoginSession({
    required int staffAccountId,
  }) async {
    final db = await database;
    final now = DateTime.now();
    final timestamp = now.toIso8601String();
    final date = '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    return db.transaction((txn) async {
      final accounts = await txn.query(
        'staff_accounts',
        where: 'id = ? AND status = ?',
        whereArgs: [staffAccountId, 'Active'],
        limit: 1,
      );
      if (accounts.isEmpty) {
        throw StateError('Staff account is not active.');
      }

      final account = accounts.first;

      final activeSessions = await txn.query(
        'staff_login_sessions',
        columns: ['id'],
        where: 'staff_account_id = ? AND session_status = ?',
        whereArgs: [staffAccountId, 'ACTIVE'],
        limit: 1,
      );

      if (activeSessions.isNotEmpty) {
        throw StateError(
          'Staff already has an active login session. Please logout first.',
        );
      }

      final ownerId = (account['owner_id'] as num).toInt();
      final staffId = account['staff_id'] as String;
      final staffName = account['staff_name'] as String;

      final attendanceRows = await txn.query(
        'staff_attendance',
        where: 'owner_id = ? AND staff_account_id = ? AND attendance_date = ?',
        whereArgs: [ownerId, staffAccountId, date],
        limit: 1,
      );

      late int attendanceId;
      if (attendanceRows.isEmpty) {
        attendanceId = await txn.insert('staff_attendance', {
          'owner_id': ownerId,
          'staff_account_id': staffAccountId,
          'staff_id_snapshot': staffId,
          'staff_name_snapshot': staffName,
          'attendance_date': date,
          'check_in_at': timestamp,
          'session_count': 1,
        });
      } else {
        attendanceId = (attendanceRows.first['id'] as num).toInt();
        await txn.rawUpdate(
          'UPDATE staff_attendance '
          'SET session_count = session_count + 1, check_out_at = NULL '
          'WHERE id = ?',
          [attendanceId],
        );
      }

      return txn.insert('staff_login_sessions', {
        'owner_id': ownerId,
        'staff_account_id': staffAccountId,
        'staff_id_snapshot': staffId,
        'staff_name_snapshot': staffName,
        'attendance_id': attendanceId,
        'login_at': timestamp,
        'session_status': 'ACTIVE',
      });
    });
  }

  Future<void> closeStaffLoginSession({
    required int sessionId,
  }) async {
    final db = await database;
    final timestamp = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final sessions = await txn.query(
        'staff_login_sessions',
        where: 'id = ? AND session_status = ?',
        whereArgs: [sessionId, 'ACTIVE'],
        limit: 1,
      );
      if (sessions.isEmpty) return;

      final session = sessions.first;
      await txn.update(
        'staff_login_sessions',
        {
          'logout_at': timestamp,
          'session_status': 'CLOSED',
        },
        where: 'id = ?',
        whereArgs: [sessionId],
      );

      final otherActive = await txn.query(
        'staff_login_sessions',
        columns: ['id'],
        where: 'staff_account_id = ? AND session_status = ?',
        whereArgs: [session['staff_account_id'], 'ACTIVE'],
        limit: 1,
      );

      if (otherActive.isEmpty) {
        await txn.update(
          'staff_attendance',
          {'check_out_at': timestamp},
          where: 'id = ?',
          whereArgs: [session['attendance_id']],
        );
      }
    });
  }

  Future<List<Map<String, Object?>>> getStaffLoginSessions(
    int ownerId,
  ) async {
    final db = await database;
    return db.query(
      'staff_login_sessions',
      columns: [
        'id',
        'staff_account_id',
        'staff_id_snapshot',
        'staff_name_snapshot',
        'login_at',
        'logout_at',
        'session_status',
      ],
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'login_at DESC, id DESC',
    );
  }

  Future<List<Map<String, Object?>>> getStaffAttendanceTimeline(
    int ownerId,
  ) async {
    final db = await database;
    return db.query(
      'staff_attendance',
      columns: [
        'id',
        'staff_account_id',
        'staff_id_snapshot',
        'staff_name_snapshot',
        'attendance_date',
        'check_in_at',
        'check_out_at',
        'session_count',
      ],
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'attendance_date DESC, id DESC',
    );
  }

  Future<int> saveStaffEmployeeAttendance({
    required int ownerId,
    required int employeeId,
    required Map<String, dynamic> attendance,
  }) async {
    final db = await database;
    final profiles = await db.query(
      'staff_employee_profiles',
      where: 'owner_id = ? AND id = ?',
      whereArgs: [ownerId, employeeId],
      limit: 1,
    );

    if (profiles.isEmpty) {
      throw ArgumentError('Staff List employee was not found.');
    }

    final profile = profiles.first;
    final decoded = jsonDecode((profile['profile_json'] ?? '{}').toString());
    final profileData = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};

    final staffId = (profileData['Staff ID'] ?? '').toString().trim();
    final staffName = (profile['full_name'] ?? '').toString().trim();
    final date = (attendance['attendance_date'] ?? '').toString().trim();

    if (staffId.isEmpty || staffName.isEmpty || date.isEmpty) {
      throw ArgumentError(
          'Staff ID, staff name and attendance date are required.');
    }

    final now = DateTime.now().toIso8601String();
    final existing = await db.query(
      'staff_employee_attendance',
      columns: ['id'],
      where: 'owner_id = ? AND employee_id = ? AND attendance_date = ?',
      whereArgs: [ownerId, employeeId, date],
      limit: 1,
    );

    final values = <String, Object?>{
      'owner_id': ownerId,
      'employee_id': employeeId,
      'staff_id_snapshot': staffId,
      'staff_name_snapshot': staffName,
      'attendance_date': date,
      'status': (attendance['status'] ?? 'Present').toString(),
      'check_in_at': attendance['check_in_at']?.toString(),
      'check_out_at': attendance['check_out_at']?.toString(),
      'working_minutes':
          int.tryParse('${attendance['working_minutes'] ?? 0}') ?? 0,
      'late_minutes': int.tryParse('${attendance['late_minutes'] ?? 0}') ?? 0,
      'notes': attendance['notes']?.toString(),
      'source': (attendance['source'] ?? 'Manual').toString(),
      'updated_at': now,
    };

    if (existing.isNotEmpty) {
      return db.update(
        'staff_employee_attendance',
        values,
        where: 'id = ? AND owner_id = ?',
        whereArgs: [existing.first['id'], ownerId],
      );
    }

    values['created_at'] = now;
    return db.insert('staff_employee_attendance', values);
  }

  Future<List<Map<String, Object?>>> getStaffEmployeeAttendance(
    int ownerId, {
    int? employeeId,
    String? startDate,
    String? endDate,
  }) async {
    final db = await database;
    final conditions = <String>['owner_id = ?'];
    final args = <Object?>[ownerId];

    if (employeeId != null) {
      conditions.add('employee_id = ?');
      args.add(employeeId);
    }
    if (startDate != null && startDate.isNotEmpty) {
      conditions.add('attendance_date >= ?');
      args.add(startDate);
    }
    if (endDate != null && endDate.isNotEmpty) {
      conditions.add('attendance_date <= ?');
      args.add(endDate);
    }

    return db.query(
      'staff_employee_attendance',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'attendance_date DESC, id DESC',
    );
  }

  Future<void> saveStaffAccountPermissions({
    required int staffAccountId,
    required int ownerId,
    required Map<String, bool> permissions,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final account = await txn.query(
        'staff_accounts',
        columns: ['id'],
        where: 'id = ? AND owner_id = ?',
        whereArgs: [staffAccountId, ownerId],
        limit: 1,
      );
      if (account.isEmpty) {
        throw StateError('Staff account not found for this owner.');
      }

      await txn.delete(
        'staff_account_permissions',
        where: 'staff_account_id = ?',
        whereArgs: [staffAccountId],
      );

      for (final entry in permissions.entries) {
        await txn.insert('staff_account_permissions', {
          'staff_account_id': staffAccountId,
          'module_key': entry.key,
          'allowed': entry.value ? 1 : 0,
          'updated_at': now,
        });
      }
    });
  }

  Future<Map<String, bool>> getStaffAccountPermissions({
    required int staffAccountId,
  }) async {
    final db = await database;
    final rows = await db.query(
      'staff_account_permissions',
      where: 'staff_account_id = ?',
      whereArgs: [staffAccountId],
    );

    return {
      for (final row in rows)
        row['module_key'] as String: (row['allowed'] as num).toInt() == 1,
    };
  }

  Future<Map<String, dynamic>?> verifyOwnerLogin({
    required String identifier,
    required String password,
  }) async {
    final db = await database;
    final rows = await db.query(
      'owner_accounts',
      where:
          '(email = ? COLLATE NOCASE OR LOWER(TRIM(mobile)) = LOWER(TRIM(?))) AND status = ?',
      whereArgs: [identifier.trim(), identifier.trim(), 'Active'],
      limit: 2,
    );

    if (rows.length != 1) return null;

    final account = Map<String, dynamic>.from(rows.first);
    final salt = base64Decode(account['password_salt'] as String);
    final enteredHash = await _hashOwnerPassword(password, salt);
    final savedHash = account['password_hash'] as String;

    if (!_constantTimeStringEquals(enteredHash, savedHash)) {
      return null;
    }

    account.remove('password_salt');
    account.remove('password_hash');
    account.remove('owner_recovery_code_salt');
    account.remove('owner_recovery_code_hash');
    return account;
  }

  Future<Map<String, dynamic>?> getOwnerAccountById(int id) async {
    final db = await database;
    final rows = await db.query(
      'owner_accounts',
      where: 'id = ? AND status = ?',
      whereArgs: [id, 'Active'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final account = Map<String, dynamic>.from(rows.first);
    account.remove('password_salt');
    account.remove('password_hash');
    account.remove('owner_recovery_code_salt');
    account.remove('owner_recovery_code_hash');
    return account;
  }

  Future<Map<String, dynamic>?> _getOwnerForPassword(
    Database db,
    int ownerId,
  ) async {
    final rows = await db.query(
      'owner_accounts',
      where: 'id = ? AND status = ?',
      whereArgs: [ownerId, 'Active'],
      limit: 1,
    );
    return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
  }

  Future<bool> _verifyOwnerPassword(
    Map<String, dynamic> account,
    String password,
  ) async {
    final salt = base64Decode(account['password_salt'] as String);
    final enteredHash = await _hashOwnerPassword(password, salt);
    return _constantTimeStringEquals(
      enteredHash,
      account['password_hash'] as String,
    );
  }

  Future<void> updateOwnerName({
    required int ownerId,
    required String ownerName,
    required String currentPassword,
  }) async {
    final db = await database;
    final account = await _getOwnerForPassword(db, ownerId);
    if (account == null ||
        !await _verifyOwnerPassword(account, currentPassword)) {
      throw StateError('Current password is incorrect.');
    }
    final name = ownerName.trim();
    if (name.isEmpty) throw StateError('Owner name cannot be empty.');
    await db.update(
      'owner_accounts',
      {'owner_name': name},
      where: 'id = ?',
      whereArgs: [ownerId],
    );
  }

  Future<void> updateOwnerEmail({
    required int ownerId,
    required String email,
    required String currentPassword,
  }) async {
    final db = await database;
    final account = await _getOwnerForPassword(db, ownerId);
    if (account == null ||
        !await _verifyOwnerPassword(account, currentPassword)) {
      throw StateError('Current password is incorrect.');
    }

    final normalizedEmail = email.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail)) {
      throw StateError('Please enter a valid email address.');
    }

    final duplicate = await db.query(
      'owner_accounts',
      columns: ['id'],
      where: 'email = ? COLLATE NOCASE AND id != ?',
      whereArgs: [normalizedEmail, ownerId],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw StateError('This email is already registered.');
    }

    await db.update(
      'owner_accounts',
      {'email': normalizedEmail},
      where: 'id = ?',
      whereArgs: [ownerId],
    );
  }

  Future<void> updateOwnerPassword({
    required int ownerId,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < 8) {
      throw StateError('New password must be at least 8 characters.');
    }
    final db = await database;
    final account = await _getOwnerForPassword(db, ownerId);
    if (account == null ||
        !await _verifyOwnerPassword(account, currentPassword)) {
      throw StateError('Current password is incorrect.');
    }

    final random = math.Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final hash = await _hashOwnerPassword(newPassword, salt);
    await db.update(
      'owner_accounts',
      {
        'password_salt': base64Encode(salt),
        'password_hash': hash,
      },
      where: 'id = ?',
      whereArgs: [ownerId],
    );
  }

  Future<String> generateOwnerRecoveryCode({
    required int ownerId,
    required String currentPassword,
  }) async {
    final db = await database;
    final account = await _getOwnerForPassword(db, ownerId);
    if (account == null ||
        !await _verifyOwnerPassword(account, currentPassword)) {
      throw StateError('Current password is incorrect.');
    }

    final random = math.Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    final code = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final hash = await _hashOwnerPassword(code, salt);

    await db.update(
      'owner_accounts',
      {
        'owner_recovery_code_salt': base64Encode(salt),
        'owner_recovery_code_hash': hash,
      },
      where: 'id = ?',
      whereArgs: [ownerId],
    );
    return code;
  }

  Future<bool> resetOwnerPasswordWithRecoveryCode({
    required String email,
    required String recoveryCode,
    required String newPassword,
  }) async {
    if (newPassword.length < 8) {
      throw StateError('New password must be at least 8 characters.');
    }

    final db = await database;
    final rows = await db.query(
      'owner_accounts',
      where: 'email = ? COLLATE NOCASE AND status = ?',
      whereArgs: [email.trim(), 'Active'],
      limit: 1,
    );
    if (rows.isEmpty) return false;

    final account = Map<String, dynamic>.from(rows.first);
    final savedSalt = account['owner_recovery_code_salt'] as String?;
    final savedHash = account['owner_recovery_code_hash'] as String?;
    if (savedSalt == null || savedHash == null) return false;

    final enteredHash = await _hashOwnerPassword(
      recoveryCode.trim().toLowerCase(),
      base64Decode(savedSalt),
    );
    if (!_constantTimeStringEquals(enteredHash, savedHash)) return false;

    final random = math.Random.secure();
    final passwordSalt = List<int>.generate(16, (_) => random.nextInt(256));
    final passwordHash = await _hashOwnerPassword(
      newPassword,
      passwordSalt,
    );

    final updated = await db.update(
      'owner_accounts',
      {
        'password_salt': base64Encode(passwordSalt),
        'password_hash': passwordHash,
        'owner_recovery_code_salt': null,
        'owner_recovery_code_hash': null,
      },
      where:
          'id = ? AND owner_recovery_code_salt = ? AND owner_recovery_code_hash = ?',
      whereArgs: [account['id'], savedSalt, savedHash],
    );
    return updated == 1;
  }

  Future<void> _createCashDrawerTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_drawers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        drawer_code TEXT NOT NULL,
        drawer_name TEXT NOT NULL DEFAULT 'Main Cash Drawer',
        location TEXT,
        status TEXT NOT NULL DEFAULT 'Active',
        created_at TEXT NOT NULL,
        updated_at TEXT,
        FOREIGN KEY (owner_id) REFERENCES owner_accounts(id)
          ON DELETE CASCADE,
        UNIQUE(owner_id, drawer_code)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_drawer_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        drawer_id INTEGER NOT NULL,
        operator_owner_id INTEGER,
        operator_name TEXT,
        opening_amount REAL NOT NULL DEFAULT 0,
        opened_at TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'Open',
        previous_session_id INTEGER,
        previous_closing_balance REAL NOT NULL DEFAULT 0,
        cash_received_from_previous_operator REAL NOT NULL DEFAULT 0,
        handover_reference TEXT,
        additional_opening_cash REAL NOT NULL DEFAULT 0,
        opening_remarks TEXT,
        opening_evidence_path TEXT,
        opening_verified INTEGER NOT NULL DEFAULT 0,
        supervisor_approval TEXT,
        actual_closing_amount REAL,
        expected_closing_amount REAL,
        cash_difference REAL,
        closing_remarks TEXT,
        closing_evidence_path TEXT,
        next_operator TEXT,
        closing_verified INTEGER NOT NULL DEFAULT 0,
        closed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT,
        FOREIGN KEY (owner_id) REFERENCES owner_accounts(id)
          ON DELETE CASCADE,
        FOREIGN KEY (drawer_id) REFERENCES cash_drawers(id),
        FOREIGN KEY (operator_owner_id) REFERENCES owner_accounts(id),
        FOREIGN KEY (previous_session_id) REFERENCES cash_drawer_sessions(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_drawer_audit (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        session_id INTEGER NOT NULL,
        action TEXT NOT NULL,
        details TEXT NOT NULL DEFAULT '{}',
        performed_by_owner_id INTEGER,
        performed_by_name TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (owner_id) REFERENCES owner_accounts(id)
          ON DELETE CASCADE,
        FOREIGN KEY (session_id) REFERENCES cash_drawer_sessions(id)
          ON DELETE CASCADE,
        FOREIGN KEY (performed_by_owner_id) REFERENCES owner_accounts(id)
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_cash_drawers_owner
      ON cash_drawers(owner_id, status)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_cash_sessions_owner_status
      ON cash_drawer_sessions(owner_id, status)
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_cash_one_open_session_per_drawer
      ON cash_drawer_sessions(owner_id, drawer_id)
      WHERE status = 'Open'
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_cash_audit_session_date
      ON cash_drawer_audit(session_id, created_at)
    ''');
  }

  String _cashDrawerNow() =>
      DateTime.now().toUtc().add(const Duration(hours: 5)).toIso8601String();

  Future<Map<String, dynamic>> getOrCreateCashDrawer(int ownerId) async {
    final db = await database;
    final rows = await db.query(
      'cash_drawers',
      where: 'owner_id = ? AND status = ?',
      whereArgs: [ownerId, 'Active'],
      orderBy: 'id ASC',
      limit: 1,
    );
    if (rows.isNotEmpty) return Map<String, dynamic>.from(rows.first);

    final now = _cashDrawerNow();
    final id = await db.insert('cash_drawers', {
      'owner_id': ownerId,
      'drawer_code': 'MAIN',
      'drawer_name': 'Main Cash Drawer',
      'status': 'Active',
      'created_at': now,
    });
    final created = await db.query(
      'cash_drawers',
      where: 'id = ? AND owner_id = ?',
      whereArgs: [id, ownerId],
      limit: 1,
    );
    if (created.isEmpty) throw StateError('Cash drawer could not be created.');
    return Map<String, dynamic>.from(created.first);
  }

  Future<Map<String, dynamic>?> getActiveCashDrawerSession(
    int ownerId, {
    int? drawerId,
  }) async {
    final db = await database;
    final rows = await db.query(
      'cash_drawer_sessions',
      where: drawerId == null
          ? 'owner_id = ? AND status = ?'
          : 'owner_id = ? AND drawer_id = ? AND status = ?',
      whereArgs:
          drawerId == null ? [ownerId, 'Open'] : [ownerId, drawerId, 'Open'],
      orderBy: 'opened_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
  }

  Future<Map<String, dynamic>?> getPreviousCashDrawerSession(
    int ownerId,
    int drawerId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'cash_drawer_sessions',
      where: 'owner_id = ? AND drawer_id = ? AND status = ?',
      whereArgs: [ownerId, drawerId, 'Closed'],
      orderBy: 'closed_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
  }

  Future<int> openCashDrawerSession({
    required int ownerId,
    required int drawerId,
    required double openingAmount,
    String? operatorName,
    double cashReceivedFromPreviousOperator = 0,
    double additionalOpeningCash = 0,
    String? handoverReference,
    String? openingRemarks,
    String? openingEvidencePath,
  }) async {
    if (openingAmount < 0 ||
        cashReceivedFromPreviousOperator < 0 ||
        additionalOpeningCash < 0) {
      throw ArgumentError('Cash amounts cannot be negative.');
    }

    final db = await database;
    return db.transaction((txn) async {
      final drawer = await txn.query(
        'cash_drawers',
        where: 'id = ? AND owner_id = ? AND status = ?',
        whereArgs: [drawerId, ownerId, 'Active'],
        limit: 1,
      );
      if (drawer.isEmpty)
        throw StateError('Selected cash drawer is unavailable.');

      final active = await txn.query(
        'cash_drawer_sessions',
        where: 'owner_id = ? AND drawer_id = ? AND status = ?',
        whereArgs: [ownerId, drawerId, 'Open'],
        limit: 1,
      );
      if (active.isNotEmpty) {
        throw StateError('This cash drawer already has an open session.');
      }

      final previous = await txn.query(
        'cash_drawer_sessions',
        where: 'owner_id = ? AND drawer_id = ? AND status = ?',
        whereArgs: [ownerId, drawerId, 'Closed'],
        orderBy: 'closed_at DESC',
        limit: 1,
      );
      final previousSession =
          previous.isEmpty ? null : Map<String, dynamic>.from(previous.first);
      final now = _cashDrawerNow();

      final sessionId = await txn.insert('cash_drawer_sessions', {
        'owner_id': ownerId,
        'drawer_id': drawerId,
        'operator_owner_id': ownerId,
        'operator_name': operatorName,
        'opening_amount': openingAmount,
        'opened_at': now,
        'status': 'Open',
        'previous_session_id': previousSession?['id'],
        'previous_closing_balance':
            (previousSession?['actual_closing_amount'] as num?)?.toDouble() ??
                0,
        'cash_received_from_previous_operator':
            cashReceivedFromPreviousOperator,
        'handover_reference': handoverReference,
        'additional_opening_cash': additionalOpeningCash,
        'opening_remarks': openingRemarks,
        'opening_evidence_path': openingEvidencePath,
        'created_at': now,
      });

      await txn.insert('cash_drawer_audit', {
        'owner_id': ownerId,
        'session_id': sessionId,
        'action': 'OPEN_DRAWER',
        'details': jsonEncode({
          'opening_amount': openingAmount,
          'cash_received_from_previous_operator':
              cashReceivedFromPreviousOperator,
          'additional_opening_cash': additionalOpeningCash,
          'drawer_id': drawerId,
        }),
        'performed_by_owner_id': ownerId,
        'performed_by_name': operatorName,
        'created_at': now,
      });
      return sessionId;
    });
  }

  Future<void> closeCashDrawerSession({
    required int ownerId,
    required int sessionId,
    required double actualClosingAmount,
    required double expectedClosingAmount,
    String? closingRemarks,
    String? closingEvidencePath,
    String? nextOperator,
  }) async {
    if (actualClosingAmount < 0 || expectedClosingAmount < 0) {
      throw ArgumentError('Cash amounts cannot be negative.');
    }

    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'cash_drawer_sessions',
        where: 'id = ? AND owner_id = ? AND status = ?',
        whereArgs: [sessionId, ownerId, 'Open'],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('No active cash session found.');

      final now = _cashDrawerNow();
      final difference = actualClosingAmount - expectedClosingAmount;
      await txn.update(
        'cash_drawer_sessions',
        {
          'actual_closing_amount': actualClosingAmount,
          'expected_closing_amount': expectedClosingAmount,
          'cash_difference': difference,
          'closing_remarks': closingRemarks,
          'closing_evidence_path': closingEvidencePath,
          'next_operator': nextOperator,
          'status': 'Closed',
          'closed_at': now,
          'updated_at': now,
        },
        where: 'id = ? AND owner_id = ? AND status = ?',
        whereArgs: [sessionId, ownerId, 'Open'],
      );

      await txn.insert('cash_drawer_audit', {
        'owner_id': ownerId,
        'session_id': sessionId,
        'action': 'CLOSE_DRAWER',
        'details': jsonEncode({
          'actual_closing_amount': actualClosingAmount,
          'expected_closing_amount': expectedClosingAmount,
          'cash_difference': difference,
        }),
        'performed_by_owner_id': ownerId,
        'created_at': now,
      });
    });
  }

  Future<List<Map<String, dynamic>>> getCashDrawerSessionHistory(
    int ownerId, {
    int? drawerId,
    int limit = 100,
  }) async {
    final db = await database;
    return db.query(
      'cash_drawer_sessions',
      where:
          drawerId == null ? 'owner_id = ?' : 'owner_id = ? AND drawer_id = ?',
      whereArgs: drawerId == null ? [ownerId] : [ownerId, drawerId],
      orderBy: 'opened_at DESC',
      limit: limit,
    );
  }

  Future<List<Map<String, dynamic>>> getCashDrawerAuditHistory(
    int ownerId,
    int sessionId,
  ) async {
    final db = await database;
    return db.query(
      'cash_drawer_audit',
      where: 'owner_id = ? AND session_id = ?',
      whereArgs: [ownerId, sessionId],
      orderBy: 'created_at DESC',
    );
  }
}
