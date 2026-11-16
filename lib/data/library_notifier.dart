import 'package:flutter/foundation.dart';

class LibraryNotifier extends ChangeNotifier {
  void bump() => notifyListeners();
}
