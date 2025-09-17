import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(MaterialApp(
    home: DirectionApp(),
    debugShowCheckedModeBanner: false,
  ));
}

class DirectionApp extends StatefulWidget {
  @override
  _DirectionAppState createState() => _DirectionAppState();
}

class _DirectionAppState extends State<DirectionApp> {
  final fromController = TextEditingController();
  final toController = TextEditingController();
  List<String> directions = [];
  bool loading = false;

  Future<Map<String, dynamic>?> getCoordinates(String address) async {
    final url =
        'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(address)}&format=json&limit=1';
    final response = await http.get(Uri.parse(url), headers: {
      // Per Nominatim usage policy, include identifying User-Agent with contact
      'User-Agent': 'my_app/1.0 (contact: youremail@example.com)',
      'Accept-Language': 'en'
    });

    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      if (data.isNotEmpty) {
        return {
          'lat': data[0]['lat'],
          'lon': data[0]['lon'],
        };
      }
    }
    return null;
  }

  String _formatOsrmStep(Map<String, dynamic> step) {
    final maneuver = step['maneuver'] as Map<String, dynamic>?;
    final type = maneuver != null ? (maneuver['type'] as String?) : null;
    final modifier = maneuver != null ? (maneuver['modifier'] as String?) : null;
    final name = (step['name'] ?? '') as String;
    final distance = (step['distance'] as num?) ?? 0;

    String action;
    switch (type) {
      case 'depart':
        action = 'Start';
        break;
      case 'arrive':
        action = 'Arrive';
        break;
      case 'turn':
        action = modifier != null ? 'Turn $modifier' : 'Turn';
        break;
      case 'merge':
        action = 'Merge';
        break;
      case 'ramp':
        action = 'Take the ramp';
        break;
      case 'on ramp':
        action = 'Take the ramp';
        break;
      case 'fork':
        action = modifier != null ? 'Keep $modifier' : 'Keep';
        break;
      case 'roundabout':
        action = 'Enter roundabout';
        break;
      case 'exit roundabout':
        action = 'Exit roundabout';
        break;
      case 'rotary':
        action = 'Enter rotary';
        break;
      case 'exit rotary':
        action = 'Exit rotary';
        break;
      case 'new name':
        action = 'Continue';
        break;
      case 'continue':
        action = 'Continue';
        break;
      case 'end of road':
        action = 'End of road';
        break;
      case 'use lane':
        action = 'Use lane';
        break;
      case 'notification':
        action = 'Continue';
        break;
      case 'off ramp':
        action = 'Take the off ramp';
        break;
      default:
        action = 'Proceed';
    }

    final roadPart = name.isNotEmpty ? ' onto $name' : '';
    final distanceMeters = distance.toStringAsFixed(0);
    return '$action$roadPart ($distanceMeters m)';
  }

  Future<void> getDirections() async {
    setState(() {
      loading = true;
      directions = [];
    });

    final from = await getCoordinates(fromController.text);
    final to = await getCoordinates(toController.text);

    if (from == null || to == null) {
      setState(() {
        loading = false;
        directions = ['Error: Could not geocode addresses.'];
      });
      return;
    }

    final osrmUrl =
        'http://router.project-osrm.org/route/v1/driving/${from['lon']},${from['lat']};${to['lon']},${to['lat']}?overview=false&steps=true&annotations=false&geometries=polyline';

    final response = await http.get(Uri.parse(osrmUrl));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['routes'] != null && data['routes'].isNotEmpty) {
        List steps = data['routes'][0]['legs'][0]['steps'];

        setState(() {
          directions = steps
              .map<String>((s) => _formatOsrmStep((s as Map).cast<String, dynamic>()))
              .toList();
          loading = false;
        });
      } else {
        setState(() {
          directions = ['No route found.'];
          loading = false;
        });
      }
    } else {
      setState(() {
        directions = ['Error fetching route from OSRM.'];
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Simple Directions App'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: fromController,
              decoration: InputDecoration(labelText: 'From Address'),
            ),
            SizedBox(height: 10),
            TextField(
              controller: toController,
              decoration: InputDecoration(labelText: 'To Address'),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: getDirections,
              child: Text('OK'),
            ),
            SizedBox(height: 20),
            loading
                ? CircularProgressIndicator()
                : Expanded(
                    child: ListView.builder(
                      itemCount: directions.length,
                      itemBuilder: (context, index) => ListTile(
                        title: Text(directions[index]),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
