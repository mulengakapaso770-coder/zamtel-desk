// Unit tests for ZamtelDesk's pure logic (no Firebase connection needed).
import 'package:flutter_test/flutter_test.dart';
import 'package:zamteldesk/core/utils.dart';
import 'package:zamteldesk/models/organisation_model.dart';
import 'package:zamteldesk/models/ticket_model.dart';
import 'package:zamteldesk/services/ticket_service.dart';

TicketModel _ticket({
  TicketStatus status = TicketStatus.received,
  DateTime? createdAt,
  int? targetHours,
}) =>
    TicketModel(
      id: 'TKT-000000',
      userID: 'u1',
      userEmail: 'a@b.zm',
      categoryID: 'network',
      subject: 's',
      description: 'd',
      status: status,
      createdAt: createdAt,
      resolveTargetHours: targetHours,
    );

void main() {
  group('Ticket lifecycle', () {
    test('follows RECEIVED -> IN_PROGRESS -> (ESCALATED) -> RESOLVED -> CLOSED', () {
      expect(kTransitions[TicketStatus.received], contains(TicketStatus.inProgress));
      expect(kTransitions[TicketStatus.received], contains(TicketStatus.escalated));
      expect(kTransitions[TicketStatus.inProgress], contains(TicketStatus.escalated));
      expect(kTransitions[TicketStatus.inProgress], contains(TicketStatus.resolved));
      expect(kTransitions[TicketStatus.escalated], contains(TicketStatus.resolved));
      expect(kTransitions[TicketStatus.resolved], [TicketStatus.closed]);
    });

    test('closing is a separate step after resolving', () {
      expect(kTransitions[TicketStatus.inProgress], isNot(contains(TicketStatus.closed)));
      expect(kTransitions[TicketStatus.escalated], isNot(contains(TicketStatus.closed)));
    });

    test('a received ticket cannot be closed without starting work', () {
      expect(kTransitions[TicketStatus.received], isNot(contains(TicketStatus.closed)));
    });

    test('closed is terminal', () {
      expect(kTransitions[TicketStatus.closed], isEmpty);
    });

    test('reads lowercase statuses and priorities from the original app', () {
      expect(TicketStatusX.parse('closed'), TicketStatus.closed);
      expect(TicketStatusX.parse('received'), TicketStatus.received);
      expect(TicketStatusX.parse('in_progress'), TicketStatus.inProgress);
      expect(TicketStatusX.parse('inProgress'), TicketStatus.inProgress);
      expect(PriorityX.parse('critical'), Priority.critical);
      expect(PriorityX.parse('high'), Priority.high);
    });

    test('status strings round-trip', () {
      for (final s in TicketStatus.values) {
        expect(TicketStatusX.parse(s.value), s);
      }
      for (final p in Priority.values) {
        expect(PriorityX.parse(p.value), p);
      }
    });
  });

  group('Corporate SLA priority floor', () {
    test('Critical org -> Critical, Priority org -> High, Standard -> no floor', () {
      expect(TicketService.floorFor(SlaTier.critical), Priority.critical);
      expect(TicketService.floorFor(SlaTier.priority), Priority.high);
      expect(TicketService.floorFor(SlaTier.standard), Priority.low);
      expect(TicketService.floorFor(null), Priority.low);
    });

    test('SLA hours match the README', () {
      expect(SlaTier.standard.hours, 48);
      expect(SlaTier.priority.hours, 24);
      expect(SlaTier.critical.hours, 4);
    });
  });

  group('Overdue flag', () {
    final created = DateTime(2026, 1, 1, 8);

    test('uses the ticket SLA target', () {
      final t = _ticket(createdAt: created, targetHours: 4);
      expect(t.isOverdueAt(created.add(const Duration(hours: 3))), isFalse);
      expect(t.isOverdueAt(created.add(const Duration(hours: 5))), isTrue);
    });

    test('defaults to 48 h for individual subscribers', () {
      final t = _ticket(createdAt: created);
      expect(t.targetHours, 48);
      expect(t.isOverdueAt(created.add(const Duration(hours: 47))), isFalse);
      expect(t.isOverdueAt(created.add(const Duration(hours: 49))), isTrue);
    });

    test('closed tickets are never overdue', () {
      final t = _ticket(status: TicketStatus.closed, createdAt: created, targetHours: 4);
      expect(t.isOverdueAt(created.add(const Duration(days: 30))), isFalse);
    });

    test('tickets without a server timestamp yet are not overdue', () {
      expect(_ticket().isOverdueAt(DateTime(2030)), isFalse);
    });
  });

  group('Location helpers', () {
    test('short Plus Code has the expected shape', () {
      // Lusaka CBD.
      final code = shortPlusCode(-15.4167, 28.2833);
      expect(code, matches(RegExp(r'^[23456789CFGHJMPQRVWX]{4}\+[23456789CFGHJMPQRVWX]{3}$')));
    });

    test('Plus Code matches the reference encoder', () {
      // Google reference example: 47.365590, 8.524997 -> 8FVC9G8F+6XQ.
      expect(shortPlusCode(47.365590, 8.524997), '9G8F+6XQ');
    });

    test('haversine distance Lusaka -> Ndola is about 275 km', () {
      final km = distanceKm(-15.4167, 28.2833, -12.9587, 28.6366);
      expect(km, closeTo(275, 20));
    });

    test('distance to self is zero', () {
      expect(distanceKm(-15.4, 28.3, -15.4, 28.3), 0);
    });
  });
}
