import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';

class RouteRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<FieldRoute>> all() async {
    // Match dashboard Routes page order (seed id), not alphabetical.
    final rows = await (await _db).query('routes', orderBy: 'id ASC');
    return rows.map(FieldRoute.fromMap).toList();
  }

  Future<List<RouteStopView>> stopsFor(int routeId) async {
    final rows = await (await _db).rawQuery(
      '''
      SELECT s.id, s.route_id, s.bin_id, s.stop_order, s.start_time, s.area,
             b.bin_no, b.stream, b.bin_type, b.location_text, b.latitude,
             b.longitude, b.qr_code
      FROM route_stops s
      JOIN bins b ON b.id = s.bin_id
      WHERE s.route_id = ?
      ORDER BY s.stop_order ASC
      ''',
      [routeId],
    );
    return rows.map(RouteStopView.fromMap).toList();
  }
}
