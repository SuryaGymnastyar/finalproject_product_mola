// Formatter angka sederhana tanpa package intl
class CurrencyFormatter {
  const CurrencyFormatter._();

  static String rupiah(double value) {
    final str = value.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }
}