import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'database_helper.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  final Set<Polyline> _polylines = {};
  final List<LatLng> _points = [];

  double _implementWidth = 0.0;
  double _operatingSpeed = 0.0;
  double _fieldEfficiency = 0.0;
  double _tfc = 0.0;
  double _efc = 0.0;

  final DatabaseHelper _dbHelper = DatabaseHelper();

  @override
  void initState() {
    super.initState();
    _requestPermission();
  }

  void _requestPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        // Handle the case where the user denies permission
        if (kDebugMode) {
          print("Location permissions are denied");
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      // Handle the case where the user has permanently denied permission
      if (kDebugMode) {
        print("Location permissions are permanently denied");
      }
      return;
    }

    _startLocationUpdates();
  }

  void _startLocationUpdates() {
    Geolocator.getPositionStream().listen((Position position) {
      if (mounted) {
        setState(() {
          final newPoint = LatLng(position.latitude, position.longitude);
          _points.add(newPoint);
          _polylines.add(
            Polyline(
              polylineId: const PolylineId('route'),
              points: _points,
              color: Colors.deepPurple,
              width: 5,
            ),
          );
          _operatingSpeed = position.speed * 3.6; // Convert m/s to km/h
        });
      }
    });
  }

  void _calculateFieldCapacity() {
    setState(() {
      _tfc = (_implementWidth * _operatingSpeed) / 10;
      _efc = (_tfc * _fieldEfficiency) / 100;
    });
  }

  void _saveData() async {
    final position = await Geolocator.getCurrentPosition();
    final data = {
      'implementWidth': _implementWidth,
      'operatingSpeed': _operatingSpeed,
      'fieldEfficiency': _fieldEfficiency,
      'tfc': _tfc,
      'efc': _efc,
      'latitude': position.latitude,
      'longitude': position.longitude,
      'timestamp': DateTime.now().toIso8601String(),
    };
    await _dbHelper.insertFieldData(data);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data saved successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Field Capacity Calculator', style: GoogleFonts.lato()),
        backgroundColor: Colors.deepPurple,
      ),
      body: FutureBuilder<Position>(
        future: Geolocator.getCurrentPosition(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final position = snapshot.data!;
            return _buildMainContent(position);
          } else if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }

  Widget _buildMainContent(Position position) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildMap(position),
            const SizedBox(height: 20),
            _buildGpsData(),
            const SizedBox(height: 20),
            _buildFieldCapacityForm(),
            const SizedBox(height: 20),
            _buildFieldCapacityResults(),
            const SizedBox(height: 20),
            _buildChart(),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveData,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Save Data'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMap(Position position) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: SizedBox(
        height: 300,
        child: GoogleMap(
          mapType: MapType.hybrid,
          initialCameraPosition: CameraPosition(
            target: LatLng(position.latitude, position.longitude),
            zoom: 18,
          ),
          onMapCreated: (GoogleMapController controller) {
            _controller.complete(controller);
          },
          polylines: _polylines,
        ),
      ),
    );
  }

  Widget _buildGpsData() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('GPS Data',
                style: GoogleFonts.lato(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            StreamBuilder<Position>(
              stream: Geolocator.getPositionStream(),
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  final position = snapshot.data!;
                  return Column(
                    children: [
                      _buildInfoRow('Latitude:', '${position.latitude.toStringAsFixed(6)}'),
                      _buildInfoRow('Longitude:', '${position.longitude.toStringAsFixed(6)}'),
                      _buildInfoRow('Speed (km/h):', '${(position.speed * 3.6).toStringAsFixed(2)}'),
                    ],
                  );
                } else {
                  return const Center(child: CircularProgressIndicator());
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.lato()),
          Text(value, style: GoogleFonts.lato(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildFieldCapacityForm() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Field Capacity Parameters',
                style: GoogleFonts.lato(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _buildTextFormField(
              label: 'Implement Width (m)',
              onChanged: (value) {
                setState(() {
                  _implementWidth = double.tryParse(value) ?? 0.0;
                });
              },
            ),
            const SizedBox(height: 10),
            _buildTextFormField(
              label: 'Field Efficiency (%)',
              onChanged: (value) {
                setState(() {
                  _fieldEfficiency = double.tryParse(value) ?? 0.0;
                });
              },
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _calculateFieldCapacity,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
              ),
              child: const Text('Calculate'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextFormField(
      {required String label, required Function(String) onChanged}) {
    return TextFormField(
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.lato(),
        border: const OutlineInputBorder(),
      ),
      onChanged: onChanged,
    );
  }

  Widget _buildFieldCapacityResults() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Field Capacity Results',
                style: GoogleFonts.lato(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _buildInfoRow(
                'Theoretical Field Capacity (ha/hr):', '${_tfc.toStringAsFixed(2)}'),
            _buildInfoRow(
                'Effective Field Capacity (ha/hr):', '${_efc.toStringAsFixed(2)}'),
          ],
        ),
      ),
    );
  }

  Widget _buildChart() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Field Capacity Chart',
                style: GoogleFonts.lato(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: _tfc > 0 ? _tfc * 1.2 : 1,
                  barGroups: [
                    BarChartGroupData(x: 0, barRods: [
                      BarChartRodData(
                          toY: _tfc,
                          color: Colors.blue,
                          width: 25,
                          borderRadius: BorderRadius.circular(4)),
                    ]),
                    BarChartGroupData(x: 1, barRods: [
                      BarChartRodData(
                          toY: _efc,
                          color: Colors.green,
                          width: 25,
                          borderRadius: BorderRadius.circular(4)),
                    ]),
                  ],
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          const style = TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          );
                          Widget text;
                          switch (value.toInt()) {
                            case 0:
                              text = const Text('TFC', style: style);
                              break;
                            case 1:
                              text = const Text('EFC', style: style);
                              break;
                            default:
                              text = const Text('', style: style);
                              break;
                          }
                          return SideTitleWidget(
                            axisSide: meta.axisSide,
                            space: 16,
                            child: text,
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
