/// Konversi nilai bertipe dari Map (SQLite / JSON) tanpa memakai `dynamic`
/// pada model domain. Field wajib yang hilang atau bertipe salah melempar
/// [FormatException] agar kegagalan tidak ditelan diam-diam.
class ModelCodec {
  const ModelCodec._();

  static String string(Object? value, String key) {
    if (value is String) return value;
    throw FormatException(
      'Field "$key" harus String, ditemukan ${value.runtimeType}',
      value?.toString(),
    );
  }

  static String? nullableString(Object? value) {
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException(
      'Field harus String atau null, ditemukan ${value.runtimeType}',
      value.toString(),
    );
  }

  static int integer(Object? value, String key) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException(
      'Field "$key" harus angka, ditemukan ${value.runtimeType}',
      value?.toString(),
    );
  }

  static double real(Object? value, String key) {
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException(
      'Field "$key" harus angka desimal, ditemukan ${value.runtimeType}',
      value?.toString(),
    );
  }

  static bool boolean(Object? value, String key) {
    if (value is bool) return value;
    if (value is int && (value == 0 || value == 1)) return value == 1;
    if (value is String) {
      final text = value.toLowerCase();
      if (text == '0' || text == 'false') return false;
      if (text == '1' || text == 'true') return true;
    }
    throw FormatException(
      'Field "$key" harus 0/1 atau bool, ditemukan ${value.runtimeType}',
      value?.toString(),
    );
  }

  static DateTime dateTime(Object? value, String key) {
    if (value is DateTime) return value;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException(
      'Field "$key" harus timestamp ISO-8601, ditemukan ${value.runtimeType}',
      value?.toString(),
    );
  }
}
