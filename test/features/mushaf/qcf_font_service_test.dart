import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/mushaf/domain/services/qcf_font_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('QcfFontService generates correct font family name for page', () {
    expect(QcfFontService.fontNameForPage(1), 'QCF_P1');
    expect(QcfFontService.fontNameForPage(10), 'QCF_P10');
    expect(QcfFontService.fontNameForPage(604), 'QCF_P604');
  });

  test('QcfFontService bounds check returns false for out-of-range page', () async {
    final service = QcfFontService();
    final invalidNegative = await service.ensureFontLoaded(0);
    final invalidOver = await service.ensureFontLoaded(605);

    expect(invalidNegative, isFalse);
    expect(invalidOver, isFalse);
  });
}
