import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';

/// Shows that the app is connected to Firebase and that data round-trips.
///
/// * Live/offline comes from Firestore snapshot metadata: `isFromCache` is
///   false only when the data was confirmed by the server.
/// * "Test sync" writes `sessions/<uid>.lastSyncCheck` with a server
///   timestamp, reads it back straight from the server and times it.
/// * For staff it also counts the records held on the server.
class FirebaseSyncCard extends StatefulWidget {
  const FirebaseSyncCard({super.key, required this.uid, required this.staff});
  final String uid;
  final bool staff;
  @override
  State<FirebaseSyncCard> createState() => _FirebaseSyncCardState();
}

class _FirebaseSyncCardState extends State<FirebaseSyncCard> {
  final _db = FirebaseFirestore.instance;
  StreamSubscription? _sub;
  bool? _live; // null until the first snapshot
  DateTime? _lastServer;
  bool _testing = false;
  String? _result;
  bool _resultOk = true;
  Map<String, int>? _counts;

  @override
  void initState() {
    super.initState();
    _sub = _db
        .collection('users')
        .doc(widget.uid)
        .snapshots(includeMetadataChanges: true)
        .listen((s) {
      if (!mounted) return;
      setState(() {
        _live = !s.metadata.isFromCache;
        if (_live!) _lastServer = DateTime.now();
      });
    }, onError: (_) {
      if (mounted) setState(() => _live = false);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _result = null;
    });
    final sw = Stopwatch()..start();
    try {
      final ref = _db.collection('sessions').doc(widget.uid);
      await ref.set({
        'userID': widget.uid,
        'lastSyncCheck': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 10));
      final snap = await ref
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 10));
      sw.stop();
      final at = (snap.data()?['lastSyncCheck'] as Timestamp?)?.toDate();
      Map<String, int>? counts;
      if (widget.staff) {
        Future<int> n(String c) async =>
            (await _db.collection(c).count().get(source: AggregateSource.server)).count ?? 0;
        final r = await Future.wait([n('tickets'), n('users'), n('organisations')]);
        counts = {'Tickets': r[0], 'Users': r[1], 'Organisations': r[2]};
      }
      if (!mounted) return;
      setState(() {
        _resultOk = true;
        _counts = counts;
        _lastServer = DateTime.now();
        _result = 'Write + read confirmed by Firebase in ${sw.elapsedMilliseconds} ms'
            '${at == null ? '' : '\nServer time: ${fmtDateTime(at.toLocal())}'}';
      });
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _resultOk = false;
          _result = 'No response from Firebase. Check the internet connection.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _resultOk = false;
          _result = 'Sync check failed: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = Firebase.app().options.projectId;
    final color = _live == null
        ? AppColors.muted
        : _live!
            ? AppColors.primary
            : AppColors.amber;
    final label = _live == null
        ? 'Connecting...'
        : _live!
            ? 'Live · synced with Firebase'
            : 'Offline · showing cached data';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.tint(color, .6))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_live == false ? Icons.cloud_off : Icons.cloud_done_outlined,
              color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 2),
              Text(
                  'Project: $project'
                  '${_lastServer == null ? '' : ' · last confirmed ${timeAgo(_lastServer).toLowerCase()}'}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            ]),
          ),
          SizedBox(
            height: 34,
            child: OutlinedButton(
              onPressed: _testing ? null : _test,
              style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: _testing
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                  : const Text('Test sync',
                      style: TextStyle(color: AppColors.primary, fontSize: 11.5)),
            ),
          ),
        ]),
        if (_result != null) ...[
          const SizedBox(height: 10),
          Text(_result!,
              style: TextStyle(
                  color: _resultOk ? AppColors.primary : AppColors.red, fontSize: 11.5)),
        ],
        if (_counts != null) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 14, runSpacing: 4, children: [
            for (final e in _counts!.entries)
              Text('${e.key} on server: ${e.value}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          ]),
        ],
      ]),
    );
  }
}
