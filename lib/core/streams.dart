import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

typedef Doc = DocumentSnapshot<Map<String, dynamic>>;

/// Live union of several queries, de-duplicated by document id. Used where
/// documents written by the original app use a different owner field
/// (e.g. createdByUid instead of userID). Emits once every query has
/// produced its first snapshot; a query that fails is treated as empty
/// so one bad query cannot hide the others.
Stream<List<Doc>> mergeQueries(List<Query<Map<String, dynamic>>> queries,
    {bool includeMetadataChanges = false}) {
  late StreamController<List<Doc>> ctrl;
  final latest = List<List<Doc>?>.filled(queries.length, null);
  final subs = <StreamSubscription>[];

  void emit() {
    if (latest.any((l) => l == null)) return;
    final byId = <String, Doc>{};
    for (final l in latest) {
      for (final d in l!) {
        byId[d.id] = d;
      }
    }
    ctrl.add(byId.values.toList());
  }

  ctrl = StreamController<List<Doc>>(
    onListen: () {
      for (var i = 0; i < queries.length; i++) {
        subs.add(queries[i]
            .snapshots(includeMetadataChanges: includeMetadataChanges)
            .listen((s) {
          latest[i] = s.docs;
          emit();
        }, onError: (_) {
          latest[i] = const [];
          emit();
        }));
      }
    },
    onCancel: () async {
      for (final s in subs) {
        await s.cancel();
      }
    },
  );
  return ctrl.stream;
}
