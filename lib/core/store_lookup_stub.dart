import 'update.dart';

Future<StoreBindings> buildStoreBindings() async =>
    const StoreBindings(lookup: NoUpdateLookup());
