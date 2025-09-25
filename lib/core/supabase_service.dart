import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static const String _url = 'https://forfjnpairmriddjozro.supabase.co'; // Reemplaza con tu URL
  static const String _anonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZvcmZqbnBhaXJtcmlkZGpvenJvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTg3NzQyNDQsImV4cCI6MjA3NDM1MDI0NH0.1nB8KV0MyOjZvDHR3JRAeMBmYpeLL1M2-twrVlyYILA'; // Reemplaza con tu key

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: _url,
      anonKey: _anonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;

  // Métodos originales que funcionaban
  static Future<List<Map<String, dynamic>>> getVehicles() async {
    final response = await client
        .from('vehicles')
        .select()
        .order('created_at', ascending: false);
    return response;
  }

  static Future<void> addVehicle({
    required String licensePlate,
    required String vehicleType,
    required String ownerName,
    String? ownerPhone,
  }) async {
    await client.from('vehicles').insert({
      'license_plate': licensePlate.toUpperCase(),
      'vehicle_type': vehicleType,
      'owner_name': ownerName,
      'owner_phone': ownerPhone,
    });
  }

  // Métodos mejorados para parqueo
  static Future<List<Map<String, dynamic>>> getActiveParkingRecords() async {
    final response = await client
        .from('parking_records')
        .select()
        .eq('is_active', true)
        .order('entry_time', ascending: false);
    return response;
  }

  static Future<void> checkInVehicle(String licensePlate) async {
    // Verificar si ya está en el parqueadero
    final existing = await client
        .from('parking_records')
        .select()
        .eq('license_plate', licensePlate.toUpperCase())
        .eq('is_active', true)
        .maybeSingle();
    
    if (existing != null) {
      throw Exception('El vehículo ya está en el parqueadero');
    }

    await client.from('parking_records').insert({
      'license_plate': licensePlate.toUpperCase(),
      'is_active': true,
    });
  }

  static Future<void> checkOutVehicle(String recordId, double fee) async {
    await client.from('parking_records').update({
      'exit_time': DateTime.now().toIso8601String(),
      'parking_fee': fee,
      'is_active': false,
    }).eq('id', recordId);
  }

  static Future<List<Map<String, dynamic>>> getParkingRates() async {
    final response = await client.from('parking_rates').select();
    return response;
  }

  // Mejorado: calcular tarifa más preciso
  static double calculateFee(DateTime entryTime, String vehicleType) {
    final rates = {
      'car': 2000.0,
      'motorcycle': 1000.0,
      'truck': 3000.0,
    };
    
    final duration = DateTime.now().difference(entryTime);
    final hours = (duration.inMinutes / 60).ceil(); // Redondear hacia arriba
    final minHours = hours < 1 ? 1 : hours; // Mínimo 1 hora
    
    return (rates[vehicleType] ?? 2000.0) * minHours;
  }

  // Nuevo: buscar historial de vehículo
  static Future<List<Map<String, dynamic>>> searchVehicleHistory(String licensePlate) async {
    final response = await client
        .from('parking_records')
        .select()
        .eq('license_plate', licensePlate.toUpperCase())
        .order('entry_time', ascending: false);
    return response;
  }
}