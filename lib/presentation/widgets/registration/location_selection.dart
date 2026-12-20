import 'package:flutter/foundation.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../../core/locations/locations_loader.dart';
import '../../../data/models/cached_location_row.dart';
import '../../../di.dart' as di;

/// The governorate and district of a registration form, with their lists.
class LocationSelection extends ChangeNotifier {
  List<CachedLocationState> states = [];
  List<CachedLocationDistrict> districts = [];
  int? stateId;
  int? districtId;
  bool _disposed = false;

  Future<void> loadStates() async {
    try {
      final rows = await di.gi<LocationsLoader>().loadStates();
      if (_disposed) return;
      states = rows;
      notifyListeners();
    } catch (_) {
      Fluttertoast.showToast(msg: 'تعذّر تحميل المحافظات');
    }
  }

  Future<void> selectState(int? id) async {
    stateId = id;
    districtId = null;
    districts = [];
    notifyListeners();
    if (id == null) return;
    try {
      final list = await di.gi<LocationsLoader>().loadDistricts(id);
      // Ignore a late reply for a governorate the user has since left.
      if (_disposed || id != stateId) return;
      districts = list;
      notifyListeners();
    } catch (_) {
      if (id != stateId) return;
      Fluttertoast.showToast(msg: 'تعذّر تحميل المديريات');
    }
  }

  void selectDistrict(int? id) {
    districtId = id;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
