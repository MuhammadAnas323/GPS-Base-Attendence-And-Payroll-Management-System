import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/payroll_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/user_provider.dart';
import '../providers/salary_provider.dart';
import '../models/payroll_model.dart';
import '../models/salary_config_model.dart';
import '../services/salary_service.dart';
import '../widgets/gradient_background.dart';

class PayrollScreen extends StatefulWidget {
  const PayrollScreen({super.key});

  @override
  State<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends State<PayrollScreen> {
  bool _configFetched = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_configFetched) {
      _configFetched = true;
      final authProv = context.read<AuthProvider>();
      final payrollProv = context.read<PayrollProvider>();
      if (authProv.user != null) {
        payrollProv.calculateMonthlyPayroll(authProv.user!.uid);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final payrollProv = context.watch<PayrollProvider>();
    final salaryProv = context.watch<SalaryProvider>();
    final userProv = context.watch<UserProvider>();
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payroll & Salary',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      extendBodyBehindAppBar: true,
      body: GradientBackground(
        child: () {
          if (payrollProv.isLoading && payrollProv.currentMonthPayroll == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                screenWidth * 0.05, 100, screenWidth * 0.05, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSalaryCard(payrollProv.currentMonthPayroll, salaryProv.salaryConfig),
                const SizedBox(height: 20),
                // Salary Config Card
                if (salaryProv.salaryConfig != null) ...[
                  _buildSalaryConfigCard(salaryProv.salaryConfig!, userProv.userData?.role ?? 'employee'),
                  const SizedBox(height: 20),
                ] else if (salaryProv.isLoading) ...[
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const Text('Recent Payslips',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87)),
                const SizedBox(height: 15),
                if (payrollProv.payrollHistory.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text('No payslips found.',
                          style: TextStyle(color: Colors.grey.shade600)),
                    ),
                  )
                else
                  ...payrollProv.payrollHistory
                      .map((p) => _buildPayslipItem(p))
                      .toList(),
              ],
            ),
          );
        }(),
      ),
    );
  }

  Widget _buildSalaryConfigCard(SalaryConfigModel config, String userRole) {
    final basic = config.basicSalary.toDouble();
    final bonus = config.bonus.toDouble();
    final deductionPerAbsent = config.deductionPerAbsent.toDouble();
    final dedPerHour = config.deductionPerHour.toDouble();
    final otPerHour = config.hourlyOvertimeSalary.toDouble();
    const currency = 'PKR';
    const role = 'Employee';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: Colors.blueAccent.withValues(alpha: 0.2), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: Colors.blue.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: Colors.indigo.withValues(alpha: 0.1),
                        shape: BoxShape.circle),
                    child: const Icon(Icons.tune_rounded,
                        color: Colors.indigo, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Salary Configuration',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87),
                        overflow: TextOverflow.ellipsis),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.indigo),
                    onPressed: () => _showEditSalaryDialog(context, config, userRole == 'admin'),
                  ),
                  if (userRole.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.indigo.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12)),
                      child: Text(role,
                          style: const TextStyle(
                              color: Colors.indigo,
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                    ),
                  ]
                ],
              ),
              const SizedBox(height: 16),
              Divider(color: Colors.grey.withValues(alpha: 0.2)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(child: _buildConfigDetail('Basic', '$currency ${basic.toStringAsFixed(0)}',
                      Icons.account_balance_wallet_outlined, Colors.blue)),
                  Expanded(child: _buildConfigDetail('Bonus', '$currency ${bonus.toStringAsFixed(0)}',
                      Icons.card_giftcard_outlined, Colors.green)),
                  Expanded(child: _buildConfigDetail('Ded/Abs', '$currency ${deductionPerAbsent.toStringAsFixed(0)}',
                      Icons.money_off_csred_outlined, Colors.red)),
                ],
              ),
              const SizedBox(height: 12),
              _buildConfigRow('Deduction per hour', '$currency ${dedPerHour.toStringAsFixed(0)}'),
              const SizedBox(height: 8),
              _buildConfigRow('Hourly Overtime Salary', '$currency ${otPerHour.toStringAsFixed(0)}'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConfigRow(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
          color: Colors.indigo.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ),
          const SizedBox(width: 8),
          Text(value,
              style: const TextStyle(
                  color: Colors.indigo,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildConfigDetail(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, size: 20, color: color.withValues(alpha: 0.8)),
        const SizedBox(height: 6),
        Text(value,
            style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 13)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 10,
                fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildSalaryCard(PayrollModel? payroll, SalaryConfigModel? config) {
    final payrollProv = context.read<PayrollProvider>();
    // If we have calculated values, use them. Otherwise fallback to payslip data.
    final netSalary = payrollProv.calculatedFinalSalary > 0 
        ? payrollProv.calculatedFinalSalary 
        : (payroll?.netSalary ?? 0.0);
    
    final basic = (config?.basicSalary ?? payroll?.basicSalary ?? 0.0).toDouble();
    final otPerHour = (config?.hourlyOvertimeSalary ?? config?.overtimeRate ?? 0.0).toDouble();
    final otPay = payrollProv.overtimeHours * otPerHour;
    final perDaySalary = basic / 30.0;
    final deduction = payrollProv.absentDays * perDaySalary;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(24),
        border:
            Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: Colors.blue.withValues(alpha: 0.15),
              blurRadius: 30,
              offset: const Offset(0, 15))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('MMMM yyyy').format(DateTime.now()),
                    style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                        fontWeight: FontWeight.w600),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12)),
                    child: const Text('Calculated',
                        style: TextStyle(
                            color: Colors.blueAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'PKR ${netSalary.toStringAsFixed(2)}',
                style: const TextStyle(
                    color: Colors.blueAccent,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1),
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              _buildBreakdownRow('Basic Salary', basic),
              _buildBreakdownRow('Bonus', config?.bonus.toDouble() ?? 0.0),
              _buildBreakdownRow('Overtime Pay (${payrollProv.overtimeHours.toStringAsFixed(1)} hrs)', otPay.toDouble()),
              _buildBreakdownRow('Absent Deduction (${payrollProv.absentDays} days)', -(deduction.toDouble()), isNegative: true),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                   Expanded(child: _metricBadge('Present', payrollProv.presentDays, Colors.green)),
                   Expanded(child: _metricBadge('Late', payrollProv.lateDays, Colors.orange)),
                   Expanded(child: _metricBadge('Absent', payrollProv.absentDays, Colors.red)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBreakdownRow(String label, double value, {bool isNegative = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: TextStyle(color: Colors.grey.shade700, fontSize: 13))),
          Text(
            '${isNegative ? "-" : ""}PKR ${value.abs().toStringAsFixed(0)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isNegative ? Colors.red : Colors.black87,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricBadge(String label, int count, Color color) {
    return Column(
      children: [
        Text(count.toString(), style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 18)),
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 10)),
      ],
    );
  }

  Widget _buildSalaryDetail(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: Colors.blueAccent.withValues(alpha: 0.7)),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 15)),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 11,
                fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildPayslipItem(PayrollModel payroll) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              shape: BoxShape.circle),
          child: const Icon(Icons.receipt_long_outlined,
              color: Colors.blueAccent, size: 22),
        ),
        title: Text(payroll.month,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(payroll.status,
              style: TextStyle(
                  color:
                      payroll.status == 'Paid' ? Colors.green : Colors.orange,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('PKR ${payroll.netSalary.toStringAsFixed(2)}',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black87)),
            const SizedBox(height: 4),
            const Text('View',
                style: TextStyle(
                    color: Colors.blueAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        onTap: () {},
      ),
    );
  }
  void _showEditSalaryDialog(BuildContext context, SalaryConfigModel config, bool isAdmin) {
    if (!isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only Admin can edit salary configuration'), backgroundColor: Colors.red),
      );
      return;
    }

    final basicCtrl = TextEditingController(text: config.basicSalary.toString());
    final bonusCtrl = TextEditingController(text: config.bonus.toString());
    final absentDedCtrl = TextEditingController(text: config.deductionPerAbsent.toString());
    final hourDedCtrl = TextEditingController(text: config.deductionPerHour.toString());
    final otSalaryCtrl = TextEditingController(text: config.hourlyOvertimeSalary.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Edit Salary Configuration',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildEditField('Basic Salary', basicCtrl, enabled: false), // Base Salary Read-only
              _buildEditField('Bonus', bonusCtrl),
              _buildEditField('Deduction per Absent', absentDedCtrl, enabled: false), // Per Day Salary (derived) Read-only
              _buildEditField('Deduction per Hour', hourDedCtrl),
              _buildEditField('Hourly Overtime Salary', otSalaryCtrl),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              final newConfig = SalaryConfigModel(
                userId: config.userId,
                basicSalary: int.tryParse(basicCtrl.text) ?? config.basicSalary,
                bonus: int.tryParse(bonusCtrl.text) ?? config.bonus,
                deductionPerAbsent: int.tryParse(absentDedCtrl.text) ?? config.deductionPerAbsent,
                deductionPerHour: int.tryParse(hourDedCtrl.text) ?? config.deductionPerHour,
                hourlyOvertimeSalary: int.tryParse(otSalaryCtrl.text) ?? config.hourlyOvertimeSalary,
              );
              
              Navigator.pop(ctx);
              await SalaryService().updateSalaryConfig(newConfig);
              
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Salary configuration updated'), backgroundColor: Colors.green),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildEditField(String label, TextEditingController controller, {bool enabled = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: enabled ? Colors.grey.shade100 : Colors.grey.shade200,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          suffixIcon: enabled ? null : const Icon(Icons.lock_outline, size: 16),
        ),
      ),
    );
  }
}
