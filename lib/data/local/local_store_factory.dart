import 'package:flutter/foundation.dart';

import 'database_helper.dart';
import 'local_inventory_store.dart';
import 'web_local_store.dart';

/// Factory untuk membuat instance [LocalInventoryStore] sesuai platform aktif.
LocalInventoryStore createDefaultLocalInventoryStore() {
  if (kIsWeb) {
    return WebLocalInventoryStore();
  }
  return DatabaseHelper();
}
