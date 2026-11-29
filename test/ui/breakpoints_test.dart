import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/ui/breakpoints.dart';

void main() {
  test('windowClassForWidth maps widths to the M3 classes', () {
    expect(windowClassForWidth(0), WindowClass.compact);
    expect(windowClassForWidth(599), WindowClass.compact);
    expect(windowClassForWidth(600), WindowClass.medium);
    expect(windowClassForWidth(839), WindowClass.medium);
    expect(windowClassForWidth(840), WindowClass.expanded);
    expect(windowClassForWidth(1200), WindowClass.expanded);
  });
}
