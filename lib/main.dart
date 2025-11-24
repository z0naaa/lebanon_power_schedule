// lib/main.dart
import 'dart:async'; // for Timer
import 'package:flutter/material.dart';

void main() {
  runApp(LebanonPowerApp());
}

class LebanonPowerApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lebanon Power',
      debugShowCheckedModeBanner: false,
      home: PowerSchedulePage(),
    );
  }
}

class PowerSchedulePage extends StatefulWidget {
  @override
  _PowerSchedulePageState createState() => _PowerSchedulePageState();
}

class _PowerSchedulePageState extends State<PowerSchedulePage> {
  // selected city shown in the dropdown
  String selectedCity = 'Beirut';

  // Simple schedule: "on" and "off" durations (in hours).
  // This is intentionally simple: cycles start at midnight (00:00).
  final Map<String, Map<String, int>> schedules = {
    'Beirut': {'on': 3, 'off': 3},
    'Saida': {'on': 2, 'off': 4},
    'Nabatieh': {'on': 4, 'off': 2},
  };

  String nextOffText = ''; // text shown to the user about next OFF
  Timer? _timer; // timer to auto-update every 30 seconds

  @override
  void initState() {
    super.initState();
    _updateNextOff(); // compute once immediately
    // auto-update every 30 seconds so the user doesn't need to press button
    _timer = Timer.periodic(Duration(seconds: 30), (_) => _updateNextOff());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Helper to format a DateTime as HH:MM (24h)
  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  // Helper to format duration to "X hr Y min"
  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    if (hours > 0 && minutes > 0) return '${hours} hr ${minutes} min';
    if (hours > 0) return '${hours} hr';
    return '${minutes} min';
  }

  // Main logic: compute when the NEXT power OFF will happen
  void _updateNextOff() {
    final now = DateTime.now();
    final schedule = schedules[selectedCity]!;
    final int onHours = schedule['on']!;
    final int offHours = schedule['off']!;
    final int cycleHours = onHours + offHours;

    // How many whole hours have passed since midnight
    final int hourOfDay = now.hour;

    // hourInCycle tells us where we are inside the on/off cycle
    final int hourInCycle = hourOfDay % cycleHours;

    // compute durations until next OFF
    DateTime nextOffTime;
    String statusNow;

    if (hourInCycle < onHours) {
      // we are currently in an ON period -> next OFF comes when this ON period ends
      statusNow = 'ON';
      final int hoursToOff = onHours - hourInCycle;
      // Keep minutes into account: subtract minutes passed in current hour
      final int minutesPassedThisHour = now.minute;
      Duration untilOff =
          Duration(hours: hoursToOff) -
          Duration(minutes: minutesPassedThisHour, seconds: now.second);
      if (untilOff.isNegative) untilOff = Duration.zero; // safety
      nextOffTime = now.add(untilOff);
      setState(() {
        nextOffText =
            'Status: $statusNow\n'
            'ON for $onHours hr | OFF for $offHours hr\n'
            'Next power OFF at ${_formatTime(nextOffTime)}\n'
            'Which is in ${_formatDuration(untilOff)}\n'
            'Current time: ${_formatTime(now)}';
      });
    } else {
      // we are currently in an OFF period -> power is already off.
      // The next power OFF will happen after this OFF, then a full ON, then the following OFF.
      statusNow = 'OFF';
      final int hoursToEndOfCycle =
          cycleHours - hourInCycle; // time until next ON
      final int minutesPassedThisHour = now.minute;
      Duration untilNextOn =
          Duration(hours: hoursToEndOfCycle) -
          Duration(minutes: minutesPassedThisHour, seconds: now.second);
      if (untilNextOn.isNegative) untilNextOn = Duration.zero;

      // after that ON will last onHours, then OFF will happen
      Duration untilNextOff = untilNextOn + Duration(hours: onHours);
      nextOffTime = now.add(untilNextOff);

      setState(() {
        nextOffText =
            'Status: $statusNow\n'
            'ON for $onHours hr | OFF for $offHours hr\n'
            'Power will turn ON in ${_formatDuration(untilNextOn)}\n'
            'Then the NEXT power OFF will be at ${_formatTime(nextOffTime)}\n'
            'Which is in ${_formatDuration(untilNextOff)}\n'
            'Current time: ${_formatTime(now)}';
      });
    }
  }

  // Manual refresh if the user wants to press a button
  void _onRefreshPressed() {
    _updateNextOff();
    // small feedback: a short message (snackbar)
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Updated'), duration: Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Lebanon Power'),
        backgroundColor: Colors.green[700],
      ),
      body: Padding(
        padding: EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select your city:', style: TextStyle(fontSize: 16)),
            SizedBox(height: 8),
            // Dropdown to choose the city
            DropdownButton<String>(
              value: selectedCity,
              items: [
                'Beirut',
                'Saida',
                'Nabatieh',
              ].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (value) {
                setState(() {
                  selectedCity = value!;
                });
                _updateNextOff(); // update immediately after change
              },
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _onRefreshPressed,
              child: Text('Refresh (or wait)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
              ),
            ),
            SizedBox(height: 24),
            // Result box
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.grey[100],
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Text(
                nextOffText.isEmpty
                    ? 'Press Refresh or wait a moment...'
                    : nextOffText,
                style: TextStyle(fontSize: 15),
              ),
            ),
            Spacer(),
          ],
        ),
      ),
    );
  }
}
