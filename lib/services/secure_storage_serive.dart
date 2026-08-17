import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      resetOnError: true,
    ),
  );

  static const _tokenKey = 'auth_token';
  static const _usernameKey = 'auth_username';
  static const _displayNameKey = 'auth_display_name';

  static Future<String?> _readSafe(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (e, stack) {
      debugPrint("SecureStorageService: Error reading key $key: $e");
      debugPrint(stack.toString());
      return null;
    }
  }

  static Future<void> _writeSafe(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (e, stack) {
      debugPrint("SecureStorageService: Error writing key $key: $e");
      debugPrint(stack.toString());
    }
  }

  static Future<void> saveToken(String token) async {
    await _writeSafe(_tokenKey, token);
  }

  static Future<String?> getToken() async {
    return await _readSafe(_tokenKey);
  }

  static Future<void> saveUsername(String username) async {
    await _writeSafe(_usernameKey, username);
  }

  static Future<String?> getUsername() async {
    return await _readSafe(_usernameKey);
  }

  static Future<void> saveDisplayName(String displayName) async {
    await _writeSafe(_displayNameKey, displayName);
  }

  static Future<String?> getDisplayName() async {
    return await _readSafe(_displayNameKey);
  }

  static Future<void> savePhoneNumber(String phoneNumber) async {
    await _writeSafe('auth_phone', phoneNumber);
  }

  static Future<String?> getPhoneNumber() async {
    return await _readSafe('auth_phone');
  }

  static Future<void> saveDistrictId(int id) async {
    await _writeSafe('auth_district_id', id.toString());
  }

  static Future<int?> getDistrictId() async {
    final val = await _readSafe('auth_district_id');
    return val != null ? int.tryParse(val) : null;
  }

  static Future<void> saveDistrictName(String name) async {
    await _writeSafe('auth_district_name', name);
  }

  static Future<String?> getDistrictName() async {
    return await _readSafe('auth_district_name');
  }

  static Future<void> saveLocalBodyId(int id) async {
    await _writeSafe('auth_local_body_id', id.toString());
  }

  static Future<int?> getLocalBodyId() async {
    final val = await _readSafe('auth_local_body_id');
    return val != null ? int.tryParse(val) : null;
  }

  static Future<void> saveLocalBodyName(String name) async {
    await _writeSafe('auth_local_body_name', name);
  }

  static Future<String?> getLocalBodyName() async {
    return await _readSafe('auth_local_body_name');
  }

  static Future<void> saveWardId(int id) async {
    await _writeSafe('auth_ward_id', id.toString());
  }

  static Future<int?> getWardId() async {
    final val = await _readSafe('auth_ward_id');
    return val != null ? int.tryParse(val) : null;
  }

  static Future<void> saveWardName(String name) async {
    await _writeSafe('auth_ward_name', name);
  }

  static Future<String?> getWardName() async {
    return await _readSafe('auth_ward_name');
  }

  static Future<void> saveCollectionHistory(String jsonStr) async {
    await _writeSafe('completed_collections_history', jsonStr);
  }

  static Future<String?> getCollectionHistory() async {
    return await _readSafe('completed_collections_history');
  }

  static Future<void> saveWalletBalances(String jsonStr) async {
    await _writeSafe('user_wallet_balances', jsonStr);
  }

  static Future<String?> getWalletBalances() async {
    return await _readSafe('user_wallet_balances');
  }

  static Future<void> saveAssignedVehicle(String mobile, String vehicleName, String vehicleNo) async {
    await _writeSafe('assigned_vehicle_name_$mobile', vehicleName);
    await _writeSafe('assigned_vehicle_no_$mobile', vehicleNo);
  }

  static Future<String?> getAssignedVehicleName(String mobile) async {
    return await _readSafe('assigned_vehicle_name_$mobile');
  }

  static Future<String?> getAssignedVehicleNo(String mobile) async {
    return await _readSafe('assigned_vehicle_no_$mobile');
  }

  static Future<void> saveCollectorId(int id) async {
    await _writeSafe('auth_collector_id', id.toString());
  }

  static Future<int?> getCollectorId() async {
    final val = await _readSafe('auth_collector_id');
    return val != null ? int.tryParse(val) : null;
  }

  static Future<void> clearAll() async {
    try {
      await _storage.deleteAll();
    } catch (e, stack) {
      debugPrint("SecureStorageService: Error clearing all: $e");
      debugPrint(stack.toString());
    }
  }
}
