import 'package:wastech_field/utils/parsers.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.employeeCode,
    required this.name,
    required this.username,
    required this.password,
    required this.role,
    required this.designation,
    required this.mobile,
    this.details,
    this.photoPath,
  });

  final int id;
  final String employeeCode;
  final String name;
  final String username;
  final String password;
  final String role;
  final String designation;
  final String mobile;
  final String? details;
  final String? photoPath;

  bool get isSupervisor => role == 'supervisor';

  factory AppUser.fromMap(Map<String, Object?> map) {
    return AppUser(
      id: asInt(map['id']),
      employeeCode: asString(map['employee_code']),
      name: asString(map['name']),
      username: asString(map['username']),
      password: asString(map['password']),
      role: asString(map['role']),
      designation: asString(map['designation']),
      mobile: asString(map['mobile']),
      details: asStringN(map['details']),
      photoPath: asStringN(map['photo_path']),
    );
  }

  Map<String, Object?> toMap() => {
    'employee_code': employeeCode,
    'name': name,
    'username': username,
    'password': password,
    'role': role,
    'designation': designation,
    'mobile': mobile,
    'details': details,
    'photo_path': photoPath,
  };

  AppUser copyWith({
    String? employeeCode,
    String? name,
    String? username,
    String? password,
    String? designation,
    String? mobile,
    String? details,
    String? photoPath,
    bool clearPhoto = false,
  }) {
    return AppUser(
      id: id,
      employeeCode: employeeCode ?? this.employeeCode,
      name: name ?? this.name,
      username: username ?? this.username,
      password: password ?? this.password,
      role: role,
      designation: designation ?? this.designation,
      mobile: mobile ?? this.mobile,
      details: details ?? this.details,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
    );
  }
}

class Site {
  const Site({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
  });

  final int id;
  final String name;
  final double latitude;
  final double longitude;
  final double radiusMeters;

  factory Site.fromMap(Map<String, Object?> map) {
    return Site(
      id: asInt(map['id']),
      name: asString(map['name']),
      latitude: asDouble(map['latitude']),
      longitude: asDouble(map['longitude']),
      radiusMeters: asDouble(map['radius_meters']),
    );
  }
}

class BinRecord {
  const BinRecord({
    required this.id,
    required this.binNo,
    required this.stream,
    required this.binType,
    required this.area,
    required this.locationText,
    this.latitude,
    this.longitude,
    required this.sensorStatus,
    required this.hasSensor,
    required this.qrCode,
  });

  final int id;
  final String binNo;
  final String stream;
  final String binType;
  final String area;
  final String locationText;
  final double? latitude;
  final double? longitude;
  final String sensorStatus;
  final bool hasSensor;
  final String qrCode;

  factory BinRecord.fromMap(Map<String, Object?> map) {
    return BinRecord(
      id: asInt(map['id']),
      binNo: asString(map['bin_no']),
      stream: asString(map['stream']),
      binType: asString(map['bin_type']),
      area: asString(map['area']),
      locationText: asString(map['location_text']),
      latitude: asDoubleN(map['latitude']),
      longitude: asDoubleN(map['longitude']),
      sensorStatus: asString(map['sensor_status']),
      hasSensor: asBool(map['has_sensor']),
      qrCode: asString(map['qr_code']),
    );
  }
}

class FieldRoute {
  const FieldRoute({required this.id, required this.name, required this.shift});

  final int id;
  final String name;
  final String shift;

  factory FieldRoute.fromMap(Map<String, Object?> map) {
    return FieldRoute(
      id: asInt(map['id']),
      name: asString(map['name']),
      shift: asString(map['shift']),
    );
  }
}

class RouteStopView {
  const RouteStopView({
    required this.id,
    required this.routeId,
    required this.binId,
    required this.stopOrder,
    required this.startTime,
    required this.area,
    required this.binNo,
    required this.stream,
    required this.binType,
    required this.locationText,
    this.latitude,
    this.longitude,
    required this.qrCode,
  });

  final int id;
  final int routeId;
  final int binId;
  final int stopOrder;
  final String startTime;
  final String area;
  final String binNo;
  final String stream;
  final String binType;
  final String locationText;
  final double? latitude;
  final double? longitude;
  final String qrCode;

  String get locationLine {
    final place = locationText.trim();
    final zone = area.trim();
    if (place.isEmpty) return zone.isEmpty ? '—' : zone;
    if (zone.isEmpty || zone == place) return place;
    return '$place, $zone';
  }

  /// Place name shown on bin cards. Falls back to the bin number.
  String get placeName {
    final place = locationLine.trim();
    if (place.isEmpty || place == '—') return binNo;
    return place;
  }

  factory RouteStopView.fromMap(Map<String, Object?> map) {
    return RouteStopView(
      id: asInt(map['id']),
      routeId: asInt(map['route_id']),
      binId: asInt(map['bin_id']),
      stopOrder: asInt(map['stop_order']),
      startTime: asString(map['start_time']),
      area: asString(map['area']),
      binNo: asString(map['bin_no']),
      stream: asString(map['stream']),
      binType: asString(map['bin_type']),
      locationText: asString(map['location_text']),
      latitude: asDoubleN(map['latitude']),
      longitude: asDoubleN(map['longitude']),
      qrCode: asString(map['qr_code']),
    );
  }

  BinRecord toBin() {
    return BinRecord(
      id: binId,
      binNo: binNo,
      stream: stream,
      binType: binType.isEmpty ? stream : binType,
      area: area,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      sensorStatus: 'Online',
      hasSensor: false,
      qrCode: qrCode,
    );
  }
}

class WeightEntry {
  const WeightEntry({
    this.id,
    required this.source,
    this.binAlertId,
    this.taskId,
    required this.binId,
    required this.stream,
    required this.entryMode,
    this.kilograms,
    required this.result,
    this.photoPath,
    this.hazardousItem,
    this.containerLabel,
    this.storedOnDate,
    required this.ewasteDryPoint,
    this.scrapMaterial,
    required this.createdBy,
    required this.createdAt,
  });

  final int? id;
  final String source;
  final int? binAlertId;
  final int? taskId;
  final int binId;
  final String stream;
  final String entryMode;
  final double? kilograms;
  final String result;
  final String? photoPath;
  final String? hazardousItem;
  final String? containerLabel;
  final String? storedOnDate;
  final bool ewasteDryPoint;
  final String? scrapMaterial;
  final int createdBy;
  final String createdAt;

  factory WeightEntry.fromMap(Map<String, Object?> map) {
    return WeightEntry(
      id: asIntN(map['id']),
      source: asString(map['source']),
      binAlertId: asIntN(map['bin_alert_id']),
      taskId: asIntN(map['task_id']),
      binId: asInt(map['bin_id']),
      stream: asString(map['stream']),
      entryMode: asString(map['entry_mode']),
      kilograms: asDoubleN(map['kilograms']),
      result: asString(map['result']),
      photoPath: asStringN(map['photo_path']),
      hazardousItem: asStringN(map['hazardous_item']),
      containerLabel: asStringN(map['container_label']),
      storedOnDate: asStringN(map['stored_on_date']),
      ewasteDryPoint: asBool(map['ewaste_dry_point']),
      scrapMaterial: asStringN(map['scrap_material']),
      createdBy: asInt(map['created_by']),
      createdAt: asString(map['created_at']),
    );
  }

  factory WeightEntry.fromAliased(Map<String, Object?> map) {
    return WeightEntry(
      id: asIntN(map['w_id']),
      source: asString(map['w_source']),
      binAlertId: asIntN(map['w_bin_alert_id']),
      taskId: asIntN(map['w_task_id']),
      binId: asInt(map['w_bin_id']),
      stream: asString(map['w_stream']),
      entryMode: asString(map['w_entry_mode']),
      kilograms: asDoubleN(map['w_kilograms']),
      result: asString(map['w_result']),
      photoPath: asStringN(map['w_photo_path']),
      hazardousItem: asStringN(map['w_hazardous_item']),
      containerLabel: asStringN(map['w_container_label']),
      storedOnDate: asStringN(map['w_stored_on_date']),
      ewasteDryPoint: asBool(map['w_ewaste_dry_point']),
      scrapMaterial: asStringN(map['w_scrap_material']),
      createdBy: asInt(map['w_created_by']),
      createdAt: asString(map['w_created_at']),
    );
  }

  Map<String, Object?> toMap({bool withId = false}) => {
    if (withId && id != null) 'id': id,
    'source': source,
    'bin_alert_id': binAlertId,
    'task_id': taskId,
    'bin_id': binId,
    'stream': stream,
    'entry_mode': entryMode,
    'kilograms': kilograms,
    'result': result,
    'photo_path': photoPath,
    'hazardous_item': hazardousItem,
    'container_label': containerLabel,
    'stored_on_date': storedOnDate,
    'ewaste_dry_point': ewasteDryPoint ? 1 : 0,
    'scrap_material': scrapMaterial,
    'created_by': createdBy,
    'created_at': createdAt,
  };

  WeightEntry copyWith({int? id}) {
    return WeightEntry(
      id: id ?? this.id,
      source: source,
      binAlertId: binAlertId,
      taskId: taskId,
      binId: binId,
      stream: stream,
      entryMode: entryMode,
      kilograms: kilograms,
      result: result,
      photoPath: photoPath,
      hazardousItem: hazardousItem,
      containerLabel: containerLabel,
      storedOnDate: storedOnDate,
      ewasteDryPoint: ewasteDryPoint,
      scrapMaterial: scrapMaterial,
      createdBy: createdBy,
      createdAt: createdAt,
    );
  }
}

class BinAlertView {
  const BinAlertView({
    required this.id,
    required this.binId,
    required this.status,
    required this.filledAt,
    this.assignedUserId,
    this.assignedName,
    required this.createdBy,
    required this.binNo,
    required this.stream,
    required this.binType,
    required this.area,
    required this.locationText,
    this.latitude,
    this.longitude,
    required this.qrCode,
    this.assigneeMobile,
    this.weight,
  });

  final int id;
  final int binId;
  final String status;
  final String filledAt;
  final int? assignedUserId;
  final String? assignedName;
  final int createdBy;
  final String binNo;
  final String stream;
  final String binType;
  final String area;
  final String locationText;
  final double? latitude;
  final double? longitude;
  final String qrCode;
  final String? assigneeMobile;
  final WeightEntry? weight;

  factory BinAlertView.fromJoined(Map<String, Object?> map) {
    final weightId = asIntN(map['w_id']);
    return BinAlertView(
      id: asInt(map['id']),
      binId: asInt(map['bin_id']),
      status: asString(map['status']),
      filledAt: asString(map['filled_at']),
      assignedUserId: asIntN(map['assigned_user_id']),
      assignedName: asStringN(map['assigned_name']),
      createdBy: asInt(map['created_by']),
      binNo: asString(map['bin_no']),
      stream: asString(map['stream']),
      binType: asString(map['bin_type']),
      area: asString(map['area']),
      locationText: asString(map['location_text']),
      latitude: asDoubleN(map['latitude']),
      longitude: asDoubleN(map['longitude']),
      qrCode: asString(map['qr_code']),
      assigneeMobile: asStringN(map['assignee_mobile']),
      weight: weightId == null ? null : WeightEntry.fromAliased(map),
    );
  }

  BinRecord toBin() {
    return BinRecord(
      id: binId,
      binNo: binNo,
      stream: stream,
      binType: binType,
      area: area,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      sensorStatus: 'Online',
      hasSensor: false,
      qrCode: qrCode,
    );
  }
}

class TaskBean {
  const TaskBean({
    required this.stream,
    required this.sortOrder,
    this.windowStart,
    this.windowEnd,
  });

  final String stream;
  final int sortOrder;
  final String? windowStart;
  final String? windowEnd;

  String get windowLabel {
    final start = windowStart?.trim() ?? '';
    final end = windowEnd?.trim() ?? '';
    if (start.isEmpty && end.isEmpty) return 'No time set';
    if (start.isNotEmpty && end.isNotEmpty) return '$start–$end';
    return start.isNotEmpty ? start : end;
  }

  factory TaskBean.fromMap(Map<String, Object?> map) {
    return TaskBean(
      stream: asString(map['stream']),
      sortOrder: asInt(map['sort_order']),
      windowStart: asStringN(map['window_start']),
      windowEnd: asStringN(map['window_end']),
    );
  }
}

class TaskView {
  const TaskView({
    required this.id,
    required this.title,
    this.description,
    required this.taskDate,
    required this.routeId,
    required this.routeName,
    required this.routeShift,
    required this.driverId,
    required this.driverName,
    required this.handler1Id,
    required this.handler1Name,
    this.handler2Id,
    this.handler2Name,
    this.handler3Id,
    this.handler3Name,
    required this.status,
    required this.createdBy,
    this.supervisorRemark,
    this.workerRemark,
    this.streams = const [],
    this.beans = const [],
  });

  final int id;
  final String title;
  final String? description;
  final String taskDate;
  final int routeId;
  final String routeName;
  final String routeShift;
  final int driverId;
  final String driverName;
  final int handler1Id;
  final String handler1Name;
  final int? handler2Id;
  final String? handler2Name;
  final int? handler3Id;
  final String? handler3Name;
  final int status;
  final int createdBy;
  final String? supervisorRemark;
  final String? workerRemark;
  final List<String> streams;
  final List<TaskBean> beans;

  bool get isCompleted => status == 1;

  /// Shift window the supervisor assigned. Every bin on the task uses it.
  String get assignedWindow {
    if (beans.isNotEmpty) {
      final start = beans.first.windowStart?.trim() ?? '';
      final end = beans.first.windowEnd?.trim() ?? '';
      if (start.isNotEmpty && end.isNotEmpty) return '$start – $end';
      if (start.isNotEmpty) return start;
      if (end.isNotEmpty) return end;
    }
    return routeShift.trim();
  }

  factory TaskView.fromMap(Map<String, Object?> map) {
    return TaskView(
      id: asInt(map['id']),
      title: asString(map['title']),
      description: asStringN(map['description']),
      taskDate: asString(map['task_date']),
      routeId: asInt(map['route_id']),
      routeName: asString(map['route_name']),
      routeShift: asString(map['route_shift']),
      driverId: asInt(map['driver_id']),
      driverName: asString(map['driver_name']),
      handler1Id: asInt(map['handler1_id']),
      handler1Name: asString(map['handler1_name']),
      handler2Id: asIntN(map['handler2_id']),
      handler2Name: asStringN(map['handler2_name']),
      handler3Id: asIntN(map['handler3_id']),
      handler3Name: asStringN(map['handler3_name']),
      status: asInt(map['status']),
      createdBy: asInt(map['created_by']),
      supervisorRemark: asStringN(map['supervisor_remark']),
      workerRemark: asStringN(map['worker_remark']),
    );
  }

  TaskView copyWith({List<String>? streams, List<TaskBean>? beans}) {
    final nextBeans = beans ?? this.beans;
    return TaskView(
      id: id,
      title: title,
      description: description,
      taskDate: taskDate,
      routeId: routeId,
      routeName: routeName,
      routeShift: routeShift,
      driverId: driverId,
      driverName: driverName,
      handler1Id: handler1Id,
      handler1Name: handler1Name,
      handler2Id: handler2Id,
      handler2Name: handler2Name,
      handler3Id: handler3Id,
      handler3Name: handler3Name,
      status: status,
      createdBy: createdBy,
      supervisorRemark: supervisorRemark,
      workerRemark: workerRemark,
      streams: streams ??
          (beans != null
              ? [for (final bean in nextBeans) bean.stream]
              : this.streams),
      beans: nextBeans,
    );
  }
}

class InspectionView {
  const InspectionView({
    required this.id,
    required this.binId,
    this.stream,
    required this.title,
    this.instructions,
    required this.inspectionDate,
    required this.inspectionTime,
    required this.driverId,
    required this.driverName,
    required this.handler1Id,
    required this.handler1Name,
    this.handler2Id,
    this.handler2Name,
    this.handler3Id,
    this.handler3Name,
    required this.status,
    this.beforeImagePath,
    this.afterImagePath,
    this.proofRemark,
    this.startDate,
    this.startTime,
    this.completeDate,
    this.completeTime,
    required this.createdBy,
    this.sourceWeightEntryId,
    required this.binNo,
  });

  final int id;
  final int binId;
  final String? stream;
  final String title;
  final String? instructions;
  final String inspectionDate;
  final String inspectionTime;
  final int driverId;
  final String driverName;
  final int handler1Id;
  final String handler1Name;
  final int? handler2Id;
  final String? handler2Name;
  final int? handler3Id;
  final String? handler3Name;
  final String status;
  final String? beforeImagePath;
  final String? afterImagePath;
  final String? proofRemark;
  final String? startDate;
  final String? startTime;
  final String? completeDate;
  final String? completeTime;
  final int createdBy;
  final int? sourceWeightEntryId;
  final String binNo;

  bool get isClosed => status == 'Closed';

  factory InspectionView.fromMap(Map<String, Object?> map) {
    return InspectionView(
      id: asInt(map['id']),
      binId: asInt(map['bin_id']),
      stream: asStringN(map['stream']),
      title: asString(map['title']),
      instructions: asStringN(map['instructions']),
      inspectionDate: asString(map['inspection_date']),
      inspectionTime: asString(map['inspection_time']),
      driverId: asInt(map['driver_id']),
      driverName: asString(map['driver_name']),
      handler1Id: asInt(map['handler1_id']),
      handler1Name: asString(map['handler1_name']),
      handler2Id: asIntN(map['handler2_id']),
      handler2Name: asStringN(map['handler2_name']),
      handler3Id: asIntN(map['handler3_id']),
      handler3Name: asStringN(map['handler3_name']),
      status: asString(map['status']),
      beforeImagePath: asStringN(map['before_image_path']),
      afterImagePath: asStringN(map['after_image_path']),
      proofRemark: asStringN(map['proof_remark']),
      startDate: asStringN(map['start_date']),
      startTime: asStringN(map['start_time']),
      completeDate: asStringN(map['complete_date']),
      completeTime: asStringN(map['complete_time']),
      createdBy: asInt(map['created_by']),
      sourceWeightEntryId: asIntN(map['source_weight_entry_id']),
      binNo: asString(map['bin_no']),
    );
  }
}

class AttendanceRecord {
  const AttendanceRecord({
    this.id,
    required this.userId,
    required this.date,
    required this.timeIn,
    this.timeOut,
    this.timeInLat,
    this.timeInLong,
    this.timeOutLat,
    this.timeOutLong,
    this.timeInImage,
    this.timeOutImage,
    required this.status,
  });

  final int? id;
  final int userId;
  final String date;
  final String timeIn;
  final String? timeOut;
  final double? timeInLat;
  final double? timeInLong;
  final double? timeOutLat;
  final double? timeOutLong;
  final String? timeInImage;
  final String? timeOutImage;
  final String status;

  String get timeOutLabel =>
      (timeOut == null || timeOut!.isEmpty) ? 'On Duty' : timeOut!;

  factory AttendanceRecord.fromMap(Map<String, Object?> map) {
    return AttendanceRecord(
      id: asIntN(map['id']),
      userId: asInt(map['user_id']),
      date: asString(map['date']),
      timeIn: asString(map['time_in']),
      timeOut: asStringN(map['time_out']),
      timeInLat: asDoubleN(map['time_in_lat']),
      timeInLong: asDoubleN(map['time_in_long']),
      timeOutLat: asDoubleN(map['time_out_lat']),
      timeOutLong: asDoubleN(map['time_out_long']),
      timeInImage: asStringN(map['time_in_image']),
      timeOutImage: asStringN(map['time_out_image']),
      status: asString(map['status']),
    );
  }

  Map<String, Object?> toMap() => {
    'user_id': userId,
    'date': date,
    'time_in': timeIn,
    'time_out': timeOut,
    'time_in_lat': timeInLat,
    'time_in_long': timeInLong,
    'time_out_lat': timeOutLat,
    'time_out_long': timeOutLong,
    'time_in_image': timeInImage,
    'time_out_image': timeOutImage,
    'status': status,
  };
}
