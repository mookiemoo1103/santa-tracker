import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:location/location.dart';

const allowedUids = <String>{
  'lJ7TrZpzC1Mh33jGtoq0lfDlMsr2',
  'Gk7Daes314crTYlF2ZUgixd3Aww1',
};

const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyAQzbJMMKQn-JQkvh6cqplPAjhWpg7aez0',
  appId: '1:178298448066:web:1e928d3043a658eaeaf35b',
  messagingSenderId: '178298448066',
  projectId: 'santa-tracker-c6acf',
  authDomain: 'santa-tracker-c6acf.firebaseapp.com',
  databaseURL: 'https://santa-tracker-c6acf-default-rtdb.firebaseio.com',
  storageBucket: 'santa-tracker-c6acf.firebasestorage.app',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  runApp(const SantaTransmitterApp());
}

class SantaTransmitterApp extends StatelessWidget {
  const SantaTransmitterApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Santa GPS Transmitter',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xffd5ad55),
            brightness: Brightness.dark,
            surface: const Color(0xff102b25),
          ),
          scaffoldBackgroundColor: const Color(0xff081b18),
          useMaterial3: true,
        ),
        home: const TransmitterHome(),
      );
}

class TransmitterHome extends StatefulWidget {
  const TransmitterHome({super.key});

  @override
  State<TransmitterHome> createState() => _TransmitterHomeState();
}

class _TransmitterHomeState extends State<TransmitterHome> {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseDatabase.instance;
  final _location = Location();
  final _email = TextEditingController();
  final _password = TextEditingController();

  StreamSubscription<LocationData>? _gpsSub;
  StreamSubscription<DatabaseEvent>? _controlSub;
  StreamSubscription<User?>? _authSub;
  bool _busy = false;
  bool _tracking = false;
  String _message = 'Sign in with the authorized Santa tracking account.';
  String _gpsStatus = 'Stopped';
  String _accuracy = '—';
  String _lastSent = '—';
  double? _lastLat;
  double? _lastLng;
  double? _historyLat;
  double? _historyLng;
  int _lastHistoryAt = 0;
  bool _startingFromControl = false;

  User? get _user => _auth.currentUser;
  bool get _authorized => _user != null && allowedUids.contains(_user!.uid);

  @override
  void initState() {
    super.initState();
    _authSub = _auth.authStateChanges().listen((user) {
      if (user != null && !allowedUids.contains(user.uid)) {
        _stopTracking(writeStopped: false);
        _auth.signOut();
        _setMessage('This Firebase account is not authorized to transmit Santa’s location.');
      } else if (user != null) {
        _listenForAdminControl();
        _setMessage('Signed in. Start Santa tracking when ready.');
      } else {
        _controlSub?.cancel();
        _controlSub = null;
        _stopTracking(writeStopped: false);
      }
      if (mounted) setState(() {});
    });
  }

  void _setMessage(String value) {
    if (mounted) setState(() => _message = value);
  }

  Future<void> _signIn() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      _setMessage('Enter the authorized Firebase email and password.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _auth.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
    } on FirebaseAuthException catch (e) {
      _setMessage('Sign-in failed: ${e.message ?? e.code}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _listenForAdminControl() {
    _controlSub?.cancel();
    _controlSub = _db.ref('santa/control/trackingEnabled').onValue.listen((event) {
      final enabled = event.snapshot.value;
      if (enabled == true && !_tracking && !_startingFromControl) {
        _startingFromControl = true;
        _startTracking(fromAdmin: true).whenComplete(() => _startingFromControl = false);
      } else if (enabled == false && _tracking) {
        _stopTracking(writeStopped: false);
        _setMessage('Tracking was turned off from Admin Control.');
      }
    }, onError: (Object error) {
      _setMessage('Could not monitor Admin Control: $error');
    });
  }

  Future<bool> _prepareLocation() async {
    var serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) serviceEnabled = await _location.requestService();
    if (!serviceEnabled) {
      _setMessage('Turn on Location Services in the phone settings, then try again.');
      return false;
    }

    var permission = await _location.hasPermission();
    if (permission == PermissionStatus.denied) {
      permission = await _location.requestPermission();
    }
    if (permission != PermissionStatus.granted &&
        permission != PermissionStatus.grantedLimited) {
      _setMessage('Precise location permission is required. Allow location access and try again.');
      return false;
    }

    // Android 11+ may require the user to choose “Allow all the time” in App Settings.
    final backgroundReady = await _location.enableBackgroundMode(
      enable: true,
      requireBackgroundPermission: true,
    );
    if (!backgroundReady) {
      _setMessage('Background location is not enabled. Open App Settings and set Location to “Allow all the time”, then return and start again.');
      return false;
    }

    await _location.changeSettings(
      accuracy: LocationAccuracy.navigation,
      interval: 2000,
      distanceFilter: 0,
      backgroundInterval: 2000,
      pausesLocationUpdatesAutomatically: false,
    );

    await _location.changeNotificationOptions(
      channelName: 'Santa GPS Tracking',
      title: 'Santa GPS is active',
      subtitle: 'Sharing Santa’s live location',
      description: 'Location tracking is running in the background.',
      onTapBringToFront: true,
    );
    return true;
  }

  Future<void> _startTracking({bool fromAdmin = false}) async {
    if (_tracking || !_authorized) return;
    setState(() {
      _busy = true;
      _gpsStatus = 'Starting…';
    });
    try {
      final ready = await _prepareLocation();
      if (!ready) {
        if (mounted) setState(() => _gpsStatus = 'Needs permission');
        return;
      }

      await _gpsSub?.cancel();
      _gpsSub = _location.onLocationChanged.listen(
        _handlePosition,
        onError: (Object error) {
          _setMessage('GPS stream error: $error');
          if (mounted) setState(() => _gpsStatus = 'GPS error');
        },
        cancelOnError: false,
      );

      await _db.ref('santa/control/trackingEnabled').set(true);
      if (mounted) {
        setState(() {
          _tracking = true;
          _gpsStatus = 'Acquiring GPS…';
        });
      }
      _setMessage(fromAdmin
          ? 'Admin Control requested tracking. Acquiring GPS…'
          : 'Background GPS started. Keep the persistent notification enabled.');
    } catch (e) {
      _setMessage('Could not start background GPS: $e');
      if (mounted) setState(() => _gpsStatus = 'Start failed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handlePosition(LocationData p) async {
    final lat = p.latitude;
    final lng = p.longitude;
    if (lat == null || lng == null || !_authorized) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final accuracy = p.accuracy;
    if (mounted) {
      setState(() {
        _lastLat = lat;
        _lastLng = lng;
        _accuracy = accuracy == null ? 'Unknown' : '${accuracy.toStringAsFixed(0)} m';
        _gpsStatus = 'Live';
        _lastSent = TimeOfDay.now().format(context);
      });
    }

    final payload = <String, Object?>{
      'lat': lat,
      'lng': lng,
      'accuracy': accuracy,
      'speedMps': (p.speed != null && p.speed! >= 0) ? p.speed : null,
      'updatedAt': now,
      'status': 'live',
    };

    try {
      // Every GPS fix updates /santa/current so the public marker stays current.
      await _db.ref('santa/current').set(payload);

      final moved = _historyLat == null ||
          _historyLng == null ||
          _distanceMeters(_historyLat!, _historyLng!, lat, lng) >= 20;
      if (moved || now - _lastHistoryAt >= 30000) {
        await _db.ref('santa/history').push().set({
          'lat': lat,
          'lng': lng,
          'accuracy': accuracy,
          'timestamp': now,
        });
        _lastHistoryAt = now;
        _historyLat = lat;
        _historyLng = lng;
      }
      if (mounted) setState(() => _message = 'GPS fix sent to the live map.');
    } catch (e) {
      _setMessage('GPS is active, but Firebase upload failed. It will retry on the next fix. $e');
    }
  }

  double _distanceMeters(double lat1, double lon1, double lat2, double lon2) {
    const radius = 6371000.0;
    double rad(double x) => x * 3.141592653589793 / 180;
    final dLat = rad(lat2 - lat1);
    final dLon = rad(lon2 - lon1);
    final a = (Math.sin(dLat / 2) * Math.sin(dLat / 2)) +
        Math.cos(rad(lat1)) * Math.cos(rad(lat2)) *
            Math.sin(dLon / 2) * Math.sin(dLon / 2);
    return radius * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  }

  Future<void> _stopTracking({bool writeStopped = true}) async {
    await _gpsSub?.cancel();
    _gpsSub = null;
    if (mounted) {
      setState(() {
        _tracking = false;
        _gpsStatus = 'Stopped';
      });
    }
    if (writeStopped && _authorized) {
      try {
        await _db.ref('santa/control/trackingEnabled').set(false);
        await _db.ref('santa/current/status').set('stopped');
      } catch (e) {
        _setMessage('GPS stopped locally, but Firebase status update failed: $e');
      }
    }
  }

  Future<void> _signOut() async {
    await _stopTracking();
    await _auth.signOut();
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    _controlSub?.cancel();
    _authSub?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎅 Santa GPS Transmitter'),
        backgroundColor: const Color(0xff102b25),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text('ST. TAMMANY FIRE PROTECTION DISTRICT NO. 11',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xfff5d477), letterSpacing: 1.1, fontSize: 12)),
                const SizedBox(height: 22),
                if (user == null || !_authorized) ...[
                  const Text('Authorized sign in', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Firebase account email', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
                  const SizedBox(height: 14),
                  FilledButton(onPressed: _busy ? null : _signIn, child: Text(_busy ? 'Signing in…' : 'SIGN IN')),
                ] else ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _statusRow('GPS status', _gpsStatus),
                          const Divider(),
                          _statusRow('Accuracy', _accuracy),
                          const Divider(),
                          _statusRow('Last GPS fix', _lastSent),
                          if (_lastLat != null && _lastLng != null) ...[
                            const Divider(),
                            _statusRow('Latitude', _lastLat!.toStringAsFixed(6)),
                            _statusRow('Longitude', _lastLng!.toStringAsFixed(6)),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: (_busy || _tracking) ? null : () => _startTracking(),
                    child: Text(_busy ? 'STARTING…' : 'START SANTA TRACKING'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xff9d3038), foregroundColor: Colors.white),
                    onPressed: _tracking ? () => _stopTracking() : null,
                    child: const Text('STOP TRACKING'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: _busy ? null : _signOut, child: const Text('SIGN OUT')),
                ],
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xff102b25), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xff426453))),
                  child: Text(_message, style: const TextStyle(height: 1.45)),
                ),
                const SizedBox(height: 16),
                const Text(
                  'For live tracking, keep Location Services enabled and allow background location. Android displays a persistent notification while GPS is active. iPhone displays its system location indicator. Force-stopping the app, disabling location, loss of GPS signal, or loss of network can interrupt updates.',
                  style: TextStyle(color: Color(0xffb8cbc4), fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusRow(String label, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xffb8cbc4))),
          Flexible(child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold))),
        ],
      );
}

// Small math helpers kept local to avoid another package dependency.
class Math {
  static double sin(double x) => _sin(x);
  static double cos(double x) => _cos(x);
  static double atan2(double y, double x) => _atan2(y, x);
  static double sqrt(double x) => _sqrt(x);
}
