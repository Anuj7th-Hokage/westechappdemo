import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';

class SiteRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<Site>> all() async {
    final rows = await (await _db).query('sites', orderBy: 'id');
    return rows.map(Site.fromMap).toList();
  }
}
