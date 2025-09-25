import 'package:flutter/material.dart';

class VehicleCard extends StatelessWidget {
  final Map<String, dynamic> vehicle;

  const VehicleCard({Key? key, required this.vehicle}) : super(key: key);

  IconData _getVehicleIcon(String type) {
    switch (type) {
      case 'car':
        return Icons.directions_car;
      case 'motorcycle':
        return Icons.motorcycle;
      case 'truck':
        return Icons.local_shipping;
      default:
        return Icons.directions_car;
    }
  }

  String _getVehicleTypeName(String type) {
    switch (type) {
      case 'car':
        return 'Carro';
      case 'motorcycle':
        return 'Moto';
      case 'truck':
        return 'Camión';
      default:
        return 'Vehículo';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Icon(
          _getVehicleIcon(vehicle['vehicle_type']),
          color: Colors.blue,
          size: 32,
        ),
        title: Text(
          vehicle['license_plate'],
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_getVehicleTypeName(vehicle['vehicle_type'])),
            Text('Propietario: ${vehicle['owner_name']}'),
            if (vehicle['owner_phone'] != null && vehicle['owner_phone'].isNotEmpty)
              Text('Teléfono: ${vehicle['owner_phone']}'),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline),
            Text(
              'Registrado',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}