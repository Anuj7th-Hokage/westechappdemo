import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/seed.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    final file = p.join(dir, 'wastech_field.db');
    _db = await openDatabase(
      file,
      version: 8,
      onCreate: (db, version) async {
        await createSchema(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        for (final table in [
          'checklist_items',
          'task_streams',
          'weight_entries',
          'inspections',
          'bin_alerts',
          'route_stops',
          'tasks',
          'attendance',
          'selected_staff',
          'bins',
          'routes',
          'sites',
          'users',
        ]) {
          await db.execute('DROP TABLE IF EXISTS $table');
        }
        await createSchema(db);
      },
      onOpen: (db) async {
        await seedIfNeeded(db);
      },
    );
    return _db!;
  }

  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_code TEXT NOT NULL,
        name TEXT NOT NULL,
        username TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        role TEXT NOT NULL,
        designation TEXT NOT NULL,
        mobile TEXT NOT NULL,
        details TEXT,
        photo_path TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE sites (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        radius_meters REAL NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE bins (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bin_no TEXT NOT NULL,
        stream TEXT NOT NULL,
        bin_type TEXT NOT NULL,
        area TEXT NOT NULL,
        location_text TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        sensor_status TEXT NOT NULL,
        has_sensor INTEGER NOT NULL,
        qr_code TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE routes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        shift TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE route_stops (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        route_id INTEGER NOT NULL,
        bin_id INTEGER NOT NULL,
        stop_order INTEGER NOT NULL,
        start_time TEXT NOT NULL,
        area TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE bin_alerts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bin_id INTEGER NOT NULL,
        status TEXT NOT NULL,
        filled_at TEXT NOT NULL,
        assigned_user_id INTEGER,
        assigned_name TEXT,
        created_by INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        task_date TEXT NOT NULL,
        route_id INTEGER NOT NULL,
        driver_id INTEGER NOT NULL,
        handler1_id INTEGER NOT NULL,
        handler2_id INTEGER,
        handler3_id INTEGER,
        status INTEGER NOT NULL,
        created_by INTEGER NOT NULL,
        supervisor_remark TEXT,
        worker_remark TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE task_streams (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER NOT NULL,
        stream TEXT NOT NULL,
        sort_order INTEGER NOT NULL,
        window_start TEXT,
        window_end TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE weight_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        source TEXT NOT NULL,
        bin_alert_id INTEGER,
        task_id INTEGER,
        bin_id INTEGER NOT NULL,
        stream TEXT NOT NULL,
        entry_mode TEXT NOT NULL,
        kilograms REAL,
        result TEXT NOT NULL,
        photo_path TEXT,
        hazardous_item TEXT,
        container_label TEXT,
        stored_on_date TEXT,
        ewaste_dry_point INTEGER NOT NULL DEFAULT 0,
        scrap_material TEXT,
        created_by INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE inspections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bin_id INTEGER NOT NULL,
        stream TEXT,
        title TEXT NOT NULL,
        instructions TEXT,
        inspection_date TEXT NOT NULL,
        inspection_time TEXT NOT NULL,
        driver_id INTEGER NOT NULL,
        handler1_id INTEGER NOT NULL,
        handler2_id INTEGER,
        handler3_id INTEGER,
        status TEXT NOT NULL,
        before_image_path TEXT,
        after_image_path TEXT,
        proof_remark TEXT,
        start_date TEXT,
        start_time TEXT,
        complete_date TEXT,
        complete_time TEXT,
        created_by INTEGER NOT NULL,
        source_weight_entry_id INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        time_in TEXT NOT NULL,
        time_out TEXT,
        time_in_lat REAL,
        time_in_long REAL,
        time_out_lat REAL,
        time_out_long REAL,
        time_in_image TEXT,
        time_out_image TEXT,
        status TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE selected_staff (
        user_id INTEGER PRIMARY KEY
      )
    ''');
  }
}
