import 'package:cloud_firestore/cloud_firestore.dart';

enum SlaTier { standard, priority, critical }

extension SlaTierX on SlaTier {
  int get hours => switch (this) {
        SlaTier.standard => 48,
        SlaTier.priority => 24,
        SlaTier.critical => 4,
      };
  String get label => switch (this) {
        SlaTier.standard => 'Standard',
        SlaTier.priority => 'Priority',
        SlaTier.critical => 'Critical',
      };
  String get labelWithHours => '$label ($hours h)';
  static SlaTier parse(String? v) => SlaTier.values
      .firstWhere((t) => t.name == v, orElse: () => SlaTier.standard);
}

class OrganisationModel {
  final String id;
  final String name;
  final String type;
  final SlaTier sla;
  final String contactPerson;
  final String contactPhone;
  final String contactEmail;
  final List<String> sites;
  final List<String> memberIds;
  final List<String> memberEmails;

  const OrganisationModel({
    required this.id,
    required this.name,
    this.type = 'Enterprise',
    this.sla = SlaTier.standard,
    this.contactPerson = '',
    this.contactPhone = '',
    this.contactEmail = '',
    this.sites = const [],
    this.memberIds = const [],
    this.memberEmails = const [],
  });

  String get contactLine => contactPhone.isEmpty
      ? contactPerson
      : '$contactPerson ($contactPhone)';

  factory OrganisationModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    List<String> l(String k) => List<String>.from(d[k] ?? const []);
    return OrganisationModel(
      id: doc.id,
      name: d['name'] ?? '',
      type: d['type'] ?? 'Enterprise',
      sla: SlaTierX.parse(d['slaTier']),
      contactPerson: d['contactPerson'] ?? '',
      contactPhone: d['contactPhone'] ?? '',
      contactEmail: d['contactEmail'] ?? '',
      sites: l('sites'),
      memberIds: l('memberIds'),
      memberEmails: l('memberEmails'),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'type': type,
        'slaTier': sla.name,
        'contactPerson': contactPerson,
        'contactPhone': contactPhone,
        'contactEmail': contactEmail,
        'sites': sites,
        'memberIds': memberIds,
        'memberEmails': memberEmails,
        'createdAt': FieldValue.serverTimestamp(),
      };
}

/// The 12 corporate accounts seen in the app. Only the Bank of Zambia contact
/// details were legible in the recordings; edit the rest in the Orgs tab.
const kPresetOrganisations = <OrganisationModel>[
  OrganisationModel(
      id: 'boz', name: 'Bank of Zambia (BoZ)', type: 'Government', sla: SlaTier.critical,
      contactPerson: 'BoZ Telecommunications & Infrastructure Unit',
      contactPhone: '+260211399300', contactEmail: 'info@boz.zm'),
  OrganisationModel(id: 'fqm', name: 'First Quantum Minerals (FQM Kansanshi/Sentinel)', type: 'Enterprise', sla: SlaTier.critical, contactPerson: 'FQM Mine Telecoms & IT Operations'),
  OrganisationModel(id: 'lwsc', name: 'Lusaka Water & Sanitation Company (LWSC)', type: 'Enterprise', sla: SlaTier.priority),
  OrganisationModel(id: 'moh', name: 'Ministry of Health (MoH Zambia)', type: 'Government', sla: SlaTier.critical),
  OrganisationModel(id: 'mopani', name: 'Mopani Copper Mines', type: 'Enterprise', sla: SlaTier.critical),
  OrganisationModel(id: 'napsa', name: 'National Pension Scheme Authority (NAPSA)', type: 'Government', sla: SlaTier.priority),
  OrganisationModel(id: 'unza', name: 'University of Zambia (UNZA)', type: 'Government', sla: SlaTier.priority),
  OrganisationModel(id: 'zcas', name: 'ZCAS University', type: 'Enterprise', sla: SlaTier.priority),
  OrganisationModel(id: 'zesco', name: 'ZESCO Limited', type: 'Enterprise', sla: SlaTier.priority),
  OrganisationModel(id: 'zra', name: 'Zambia Revenue Authority (ZRA)', type: 'Government', sla: SlaTier.critical, contactPerson: 'ZRA IT & Corporate Taxpayer Helpdesk'),
  OrganisationModel(id: 'zamtelcorp', name: 'Zamtel Corporate & SME Services', type: 'Enterprise', sla: SlaTier.priority),
  OrganisationModel(id: 'zanaco', name: 'Zanaco (Zambia National Commercial Bank)', type: 'Enterprise', sla: SlaTier.priority),
];
