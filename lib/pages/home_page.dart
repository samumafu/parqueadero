import 'package:flutter/material.dart';
import '../core/supabase_service.dart';
import '../widgets/vehicle_card.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _vehicles = [];
  List<Map<String, dynamic>> _activeParkings = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final vehicles = await SupabaseService.getVehicles();
      final parkings = await SupabaseService.getActiveParkingRecords();
      
      setState(() {
        _vehicles = vehicles;
        _activeParkings = parkings;
      });
    } catch (e) {
      _showErrorSnackBar('Error al cargar datos: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  Future<void> _showAddVehicleDialog() async {
    final formKey = GlobalKey<FormState>();
    String licensePlate = '';
    String vehicleType = 'car';
    String ownerName = '';
    String ownerPhone = '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Agregar Vehículo'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                decoration: InputDecoration(labelText: 'Placa'),
                textCapitalization: TextCapitalization.characters,
                validator: (value) => value?.isEmpty ?? true ? 'Campo requerido' : null,
                onSaved: (value) => licensePlate = value!,
              ),
              DropdownButtonFormField<String>(
                value: vehicleType,
                decoration: InputDecoration(labelText: 'Tipo de Vehículo'),
                items: [
                  DropdownMenuItem(value: 'car', child: Text('Carro')),
                  DropdownMenuItem(value: 'motorcycle', child: Text('Moto')),
                  DropdownMenuItem(value: 'truck', child: Text('Camión')),
                ],
                onChanged: (value) => vehicleType = value!,
              ),
              TextFormField(
                decoration: InputDecoration(labelText: 'Nombre del Propietario'),
                validator: (value) => value?.isEmpty ?? true ? 'Campo requerido' : null,
                onSaved: (value) => ownerName = value!,
              ),
              TextFormField(
                decoration: InputDecoration(labelText: 'Teléfono (opcional)'),
                onSaved: (value) => ownerPhone = value ?? '',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                formKey.currentState!.save();
                try {
                  await SupabaseService.addVehicle(
                    licensePlate: licensePlate,
                    vehicleType: vehicleType,
                    ownerName: ownerName,
                    ownerPhone: ownerPhone,
                  );
                  Navigator.pop(context);
                  _showSuccessSnackBar('Vehículo agregado exitosamente');
                  _loadData();
                } catch (e) {
                  _showErrorSnackBar('Error al agregar vehículo: $e');
                }
              }
            },
            child: Text('Agregar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCheckInDialog() async {
    String licensePlate = '';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Registrar Entrada'),
        content: TextField(
          decoration: InputDecoration(labelText: 'Placa del Vehículo'),
          textCapitalization: TextCapitalization.characters,
          onChanged: (value) => licensePlate = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (licensePlate.isNotEmpty) {
                try {
                  await SupabaseService.checkInVehicle(licensePlate);
                  Navigator.pop(context);
                  _showSuccessSnackBar('Entrada registrada exitosamente');
                  _loadData();
                } catch (e) {
                  _showErrorSnackBar(e.toString().replaceAll('Exception: ', ''));
                }
              }
            },
            child: Text('Registrar'),
          ),
        ],
      ),
    );
  }

  Future<void> _checkOutVehicle(Map<String, dynamic> record) async {
    final entryTime = DateTime.parse(record['entry_time']);
    final fee = SupabaseService.calculateFee(entryTime, 'car'); // Simplificado por ahora
    final duration = DateTime.now().difference(entryTime);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Registrar Salida'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Placa: ${record['license_plate']}'),
            Text('Entrada: ${entryTime.toString().substring(0, 19)}'),
            Text('Tiempo: ${duration.inHours}h ${duration.inMinutes % 60}m'),
            Text('Tarifa: \$${fee.toStringAsFixed(0)}',
                 style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await SupabaseService.checkOutVehicle(record['id'], fee);
                Navigator.pop(context);
                _showSuccessSnackBar('Salida registrada exitosamente');
                _loadData();
              } catch (e) {
                _showErrorSnackBar('Error al registrar salida: $e');
              }
            },
            child: Text('Registrar Salida'),
          ),
        ],
      ),
    );
  }

  // Nueva función de búsqueda simple
  Future<void> _showSearchDialog() async {
    String searchPlate = '';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Buscar Vehículo'),
        content: TextField(
          decoration: InputDecoration(
            labelText: 'Placa del Vehículo',
            hintText: 'ABC123',
          ),
          textCapitalization: TextCapitalization.characters,
          onChanged: (value) => searchPlate = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (searchPlate.isNotEmpty) {
                try {
                  final history = await SupabaseService.searchVehicleHistory(searchPlate);
                  Navigator.pop(context);
                  _showSearchResults(searchPlate, history);
                } catch (e) {
                  _showErrorSnackBar('Error en búsqueda: $e');
                }
              }
            },
            child: Text('Buscar'),
          ),
        ],
      ),
    );
  }

  void _showSearchResults(String plate, List<Map<String, dynamic>> results) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Historial: $plate'),
        content: Container(
          width: double.maxFinite,
          height: 300,
          child: results.isEmpty
              ? Center(child: Text('No se encontraron registros'))
              : ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final record = results[index];
                    final entryTime = DateTime.parse(record['entry_time']);
                    return ListTile(
                      title: Text('${entryTime.toString().substring(0, 19)}'),
                      subtitle: record['exit_time'] != null
                          ? Text('Salida: ${record['exit_time'].substring(0, 19)} - \$${record['parking_fee']?.toStringAsFixed(0)}')
                          : Text('EN PARQUEADERO', style: TextStyle(color: Colors.green)),
                      leading: Icon(
                        record['is_active'] ? Icons.local_parking : Icons.check_circle,
                        color: record['is_active'] ? Colors.green : Colors.grey,
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Parqueadero'),
        actions: [
          IconButton(
            icon: Icon(Icons.search),
            onPressed: _showSearchDialog,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: Icon(Icons.directions_car), text: 'Vehículos'),
            Tab(icon: Icon(Icons.local_parking), text: 'En Parqueadero'),
            Tab(icon: Icon(Icons.add_circle), text: 'Acciones'),
          ],
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // Tab de Vehículos registrados
                ListView.builder(
                  itemCount: _vehicles.length,
                  itemBuilder: (context, index) {
                    final vehicle = _vehicles[index];
                    return VehicleCard(vehicle: vehicle);
                  },
                ),
                // Tab de Parqueadero Activo (ESTA ES LA VISTA PRINCIPAL)
                _activeParkings.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.local_parking, size: 64, color: Colors.grey),
                            SizedBox(height: 16),
                            Text('No hay vehículos en el parqueadero',
                                style: TextStyle(fontSize: 18, color: Colors.grey)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _activeParkings.length,
                        itemBuilder: (context, index) {
                          final parking = _activeParkings[index];
                          final entryTime = DateTime.parse(parking['entry_time']);
                          final duration = DateTime.now().difference(entryTime);
                          return Card(
                            margin: EdgeInsets.all(8),
                            child: ListTile(
                              leading: Icon(Icons.local_parking, color: Colors.green),
                              title: Text(parking['license_plate'],
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Entrada: ${entryTime.toString().substring(0, 19)}'),
                                  Text('Tiempo: ${duration.inHours}h ${duration.inMinutes % 60}m'),
                                ],
                              ),
                              trailing: ElevatedButton(
                                onPressed: () => _checkOutVehicle(parking),
                                child: Text('Salida'),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              ),
                            ),
                          );
                        },
                      ),
                // Tab de Acciones
                Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Resumen rápido
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(
                                children: [
                                  Text('${_activeParkings.length}',
                                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green)),
                                  Text('En Parqueadero'),
                                ],
                              ),
                              Column(
                                children: [
                                  Text('${_vehicles.length}',
                                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue)),
                                  Text('Registrados'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _showCheckInDialog,
                          icon: Icon(Icons.login),
                          label: Text('Registrar Entrada'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.all(16),
                            backgroundColor: Colors.green,
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _showAddVehicleDialog,
                          icon: Icon(Icons.add),
                          label: Text('Agregar Vehículo'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.all(16),
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _showSearchDialog,
                          icon: Icon(Icons.search),
                          label: Text('Buscar Historial'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.all(16),
                            backgroundColor: Colors.blue,
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _loadData,
                          icon: Icon(Icons.refresh),
                          label: Text('Actualizar Datos'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.all(16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}