import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:suchigo_collector/model/waste_model.dart';
import 'package:suchigo_collector/model/bag_model.dart';
import 'package:suchigo_collector/model/waste_type_model.dart';
import 'package:suchigo_collector/services/api_client.dart';

class WasteProvider extends ChangeNotifier {
  List<WasteModel> wasteList = [];
  List<BagModel> bags = [];
  List<WasteTypeModel> wasteTypes = [];
  bool _loading = false;

  bool get loading => _loading;

  void _setLoading(bool v) {
    _loading = v;
    notifyListeners();
  }


 

  final String baseUrl = "https://suchigo.pythonanywhere.com/api/waste-entries/";

 
  Future<void> fetchWasteEntries() async {
    _setLoading(true);

    try {
      final response = await http.get(Uri.parse(baseUrl));
      debugPrint('[http] GET $baseUrl -> status=${response.statusCode} body=${response.body}');

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        wasteList = data.map((e) => WasteModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('[http] ERROR GET $baseUrl -> error=$e');
    }

    _setLoading(false);
  }

  Future<bool> addWasteEntry(Map<String, dynamic> payload) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(payload),
      );
      debugPrint('[http] POST $baseUrl -> status=${response.statusCode} body=${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        throw Exception("Server Error: ${response.body}");
      }
    } catch (e) {
      debugPrint('[http] ERROR POST $baseUrl -> error=$e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> fetchBags() async {
    _setLoading(true);
    try {
      final response = await ApiClient.instance.get('bags/');
      if (response.statusCode == 200) {
        final List data = response.data;
        bags = data.map((e) => BagModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('Error fetching bags: $e');
    } finally {
      if (bags.isEmpty) {
        bags = [
          BagModel(size: 'SMALL', price: 5.0, description: 'Small waste bag', isActive: true),
          BagModel(size: 'MEDIUM', price: 7.0, description: 'Medium waste bag', isActive: true),
          BagModel(size: 'LARGE', price: 10.0, description: 'Large waste bag', isActive: true),
        ];
      }
      _setLoading(false);
    }
  }

  Future<void> fetchWasteTypes() async {
    _setLoading(true);
    try {
      final response = await ApiClient.instance.get('waste-types/');
      if (response.statusCode == 200) {
        final List data = response.data;
        wasteTypes = data.map((e) => WasteTypeModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('Error fetching waste types: $e');
    } finally {
      if (wasteTypes.isEmpty) {
        wasteTypes = [
          WasteTypeModel(name: 'SANITARY PAD', description: 'Sanitary pad waste', isActive: true),
          WasteTypeModel(name: 'MEDICAL WASTE', description: 'Medical waste category', isActive: true),
          WasteTypeModel(name: 'ADULT DIAPER', description: 'Adult diaper waste', isActive: true),
          WasteTypeModel(name: 'KIDS DIAPER', description: 'Kids diaper waste', isActive: true),
          WasteTypeModel(name: 'HAIR', description: 'Hair waste', isActive: true),
        ];
      }
      _setLoading(false);
    }
  }

  Future<bool> createBag(BagModel bag) async {
    _setLoading(true);
    try {
      final response = await ApiClient.instance.post(
        'bags/',
        data: bag.toJson(),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await fetchBags();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error creating bag: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> createWasteType(WasteTypeModel wasteType) async {
    _setLoading(true);
    try {
      final response = await ApiClient.instance.post(
        'waste-types/',
        data: wasteType.toJson(),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await fetchWasteTypes();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error creating waste type: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }
}
