int asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.parse(value.toString());
}

int? asIntN(Object? value) => value == null ? null : asInt(value);

double asDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.parse(value.toString());
}

double? asDoubleN(Object? value) => value == null ? null : asDouble(value);

bool asBool(Object? value) => asInt(value) == 1;

String asString(Object? value) => value?.toString() ?? '';

String? asStringN(Object? value) => value?.toString();
