import 'package:flutter/material.dart';

class ComplaintCategory {
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  const ComplaintCategory(this.id, this.label, this.icon, this.color);
}

/// Controlled vocabulary for complaint classification (Categories entity).
const kCategories = <ComplaintCategory>[
  ComplaintCategory('network', 'Network / Signal Coverage', Icons.signal_cellular_alt, Color(0xFF3B9EFF)),
  ComplaintCategory('fibre', 'Fiber Optic / Corporate Leased Line', Icons.cable, Color(0xFFA779FF)),
  ComplaintCategory('data', 'Data Bundles & Mobile Internet', Icons.data_usage, Color(0xFF22D3EE)),
  ComplaintCategory('billing', 'Billing Dispute & Invoicing', Icons.receipt_long, Color(0xFFFFB020)),
  ComplaintCategory('kwacha', 'Zamtel Kwacha / Mobile Money', Icons.account_balance_wallet, Color(0xFF00C46A)),
  ComplaintCategory('sim', 'SIM Card / eSIM & Registration', Icons.sim_card, Color(0xFFF472B6)),
  ComplaintCategory('voice', 'Voice Call Quality & Drop Calls', Icons.phone_in_talk, Color(0xFF4ADE80)),
  ComplaintCategory('pbx', 'Corporate PBX & VoIP Services', Icons.headset_mic, Color(0xFF818CF8)),
  ComplaintCategory('router', 'Router / Modem & Hardware CPE', Icons.router, Color(0xFFFB923C)),
  ComplaintCategory('sms', 'SMS & Value Added Services', Icons.sms, Color(0xFF2DD4BF)),
  ComplaintCategory('other', 'Other / General Service Inquiry', Icons.help_outline, Color(0xFF93B5A5)),
];

ComplaintCategory categoryById(String? id) => kCategories.firstWhere(
    (c) => c.id == id,
    orElse: () => kCategories.last);

const kOrgTypes = ['Enterprise', 'Government', 'Small Business'];
const kAppVersion = 'ZamtelDesk v1.0.0';
const kAppFooter = 'ZCAS University Final Year Project';
