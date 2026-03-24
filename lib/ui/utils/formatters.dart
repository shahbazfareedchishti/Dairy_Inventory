String formatDate(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

String formatKg(double value) => '${value.toStringAsFixed(2)} kg';

String formatLiters(double value) => '${value.toStringAsFixed(2)} L';
