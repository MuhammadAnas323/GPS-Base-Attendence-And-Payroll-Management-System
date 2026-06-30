import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../models/chat_model.dart';
import '../../models/employee_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/employee_provider.dart';
import '../widgets/custom_avatar.dart';
import 'chat_detail_screen.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<EmployeeProvider>(
      builder: (context, empProvider, _) {
        final employees = empProvider.employees;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Admin Chat', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const Text('Direct messages with employees', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              Expanded(
                child: employees.isEmpty
                    ? const Center(child: Text('No employees available', style: TextStyle(color: AppColors.textSecondary)))
                    : Consumer<ChatProvider>(
                        builder: (context, chatProvider, _) {
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final isWide = constraints.maxWidth >= 768;
                              return isWide
                                  ? _WideLayout(employees: employees, chatProvider: chatProvider)
                                  : _NarrowLayout(employees: employees, chatProvider: chatProvider);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Wide Layout: side-by-side list + chat ────────────────────────────────────
class _WideLayout extends StatefulWidget {
  final List<EmployeeModel> employees;
  final ChatProvider chatProvider;
  const _WideLayout({required this.employees, required this.chatProvider});

  @override
  State<_WideLayout> createState() => _WideLayoutState();
}

class _WideLayoutState extends State<_WideLayout> {
  EmployeeModel? _selectedEmployee;
  String? _activeChatId;
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<EmployeeModel> get _filteredEmployees {
    if (_searchQuery.isEmpty) return widget.employees;
    final q = _searchQuery.toLowerCase();
    return widget.employees.where((e) => 
      e.name.toLowerCase().contains(q) || e.email.toLowerCase().contains(q)
    ).toList();
  }

  Future<void> _openChat(EmployeeModel emp) async {
    final authProvider = context.read<AuthProvider>();
    final adminId = authProvider.currentAdmin?.id ?? 'admin';
    final chatId = await widget.chatProvider.createOrGetChat(
      adminId: adminId,
      employeeId: emp.id,
      employeeName: emp.name,
      employeePhotoUrl: emp.photoUrl,
    );
    widget.chatProvider.listenToMessages(chatId);
    setState(() {
      _selectedEmployee = emp;
      _activeChatId = chatId;
    });
  }

  ChatModel _emptyChatFor(EmployeeModel emp) {
    return ChatModel(
      chatId: '',
      adminId: '',
      employeeId: emp.id,
      employeeName: emp.name,
      employeePhotoUrl: emp.photoUrl,
      lastMessage: '',
      lastMessageTime: DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Employee list panel
        SizedBox(
          width: 280,
          child: Card(
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.people_outline, color: AppColors.primary, size: 18),
                      SizedBox(width: 8),
                      Text('Employees', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: TextField(
                    controller: _searchCtrl,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search employees...',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppColors.border.withOpacity(0.5))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppColors.border.withOpacity(0.5))),
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
                const SizedBox(height: 8),
                const Divider(height: 1),
                Expanded(
                  child: _filteredEmployees.isEmpty
                      ? const Center(child: Text('No results', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)))
                      : ListView.separated(
                          itemCount: _filteredEmployees.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final emp = _filteredEmployees[i];
                      final isSelected = _selectedEmployee?.id == emp.id;
                      final chat = widget.chatProvider.chats.firstWhere(
                        (c) => c.employeeId == emp.id,
                        orElse: () => _emptyChatFor(emp),
                      );
                      return ListTile(
                        selected: isSelected,
                        selectedTileColor: AppColors.primary.withOpacity(0.08),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        leading: CustomAvatar(imageUrl: emp.photoUrl, name: emp.name, radius: 20),
                        title: Text(
                          emp.name,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            fontSize: 13,
                            color: isSelected ? AppColors.primary : null,
                          ),
                        ),
                        subtitle: Text(
                          chat.lastMessage.isNotEmpty ? chat.lastMessage : 'Tap to start chatting',
                          style: const TextStyle(fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                        trailing: chat.lastMessage.isNotEmpty
                            ? Text(
                                DateFormat('h:mm a').format(chat.lastMessageTime),
                                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                              )
                            : null,
                        onTap: () => _openChat(emp),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        // Chat detail panel
        Expanded(
          child: _activeChatId == null || _selectedEmployee == null
              ? Card(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_bubble_outline, size: 64, color: AppColors.textSecondary.withOpacity(0.4)),
                        const SizedBox(height: 12),
                        const Text(
                          'Select an employee to start chatting',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                )
              : ChatDetailScreen(
                  chatId: _activeChatId!,
                  employee: _selectedEmployee!,
                  embedded: true,
                ),
        ),
      ],
    );
  }
}

// ─── Narrow (Mobile) Layout ───────────────────────────────────────────────────
class _NarrowLayout extends StatefulWidget {
  final List<EmployeeModel> employees;
  final ChatProvider chatProvider;
  const _NarrowLayout({required this.employees, required this.chatProvider});

  @override
  State<_NarrowLayout> createState() => _NarrowLayoutState();
}

class _NarrowLayoutState extends State<_NarrowLayout> {
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<EmployeeModel> get _filteredEmployees {
    if (_searchQuery.isEmpty) return widget.employees;
    final q = _searchQuery.toLowerCase();
    return widget.employees.where((e) => 
      e.name.toLowerCase().contains(q) || e.email.toLowerCase().contains(q)
    ).toList();
  }

  ChatModel _emptyChatFor(EmployeeModel emp) {
    return ChatModel(
      chatId: '',
      adminId: '',
      employeeId: emp.id,
      employeeName: emp.name,
      employeePhotoUrl: emp.photoUrl,
      lastMessage: '',
      lastMessageTime: DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search people...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _filteredEmployees.isEmpty
                ? const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('No employees found')))
                : ListView.separated(
                    itemCount: _filteredEmployees.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final emp = _filteredEmployees[i];
                      final chat = widget.chatProvider.chats.firstWhere(
                        (c) => c.employeeId == emp.id,
                        orElse: () => _emptyChatFor(emp),
                      );
                      return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: CustomAvatar(imageUrl: emp.photoUrl, name: emp.name, radius: 22),
            title: Text(emp.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              chat.lastMessage.isNotEmpty ? chat.lastMessage : 'Tap to chat',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            onTap: () async {
              final authProvider = context.read<AuthProvider>();
              final chatProvider = context.read<ChatProvider>();
              final adminId = authProvider.currentAdmin?.id ?? 'admin';
              final chatId = await chatProvider.createOrGetChat(
                adminId: adminId,
                employeeId: emp.id,
                employeeName: emp.name,
                employeePhotoUrl: emp.photoUrl,
              );
              chatProvider.listenToMessages(chatId);
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatDetailScreen(chatId: chatId, employee: emp, embedded: false),
                  ),
                );
              }
            },
          );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
