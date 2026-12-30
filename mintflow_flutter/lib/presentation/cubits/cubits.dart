import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../../data/datasources/service_locator.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Mint2Save Cubits — one per domain area.
// Pattern: state sealed class (loading / loaded / error) + Cubit.
// Screens call cubit methods; UI reacts to BlocBuilder.
// ─────────────────────────────────────────────────────────────────────────────

// ═══════════════════════════════════════════════════════════════════════════
// Dashboard
// ═══════════════════════════════════════════════════════════════════════════

abstract class DashboardState extends Equatable {
  const DashboardState();
}

class DashboardInitial extends DashboardState {
  const DashboardInitial();
  @override
  List get props => [];
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
  @override
  List get props => [];
}

class DashboardLoaded extends DashboardState {
  final DashboardSummary summary;
  const DashboardLoaded(this.summary);
  @override
  List get props => [summary];
}

class DashboardError extends DashboardState {
  final String message;
  const DashboardError(this.message);
  @override
  List get props => [message];
}

class DashboardCubit extends Cubit<DashboardState> {
  final DashboardRepository _repo;
  DashboardCubit()
      : _repo = ServiceLocator.instance.dashboard,
        super(const DashboardInitial());

  Future<void> load({int? year, int? month, bool forceRefresh = false}) async {
    emit(const DashboardLoading());
    try {
      final summary = await _repo.getSummary(
          year: year, month: month, forceRefresh: forceRefresh);
      emit(DashboardLoaded(summary));
    } catch (e) {
      emit(DashboardError(_msg(e)));
    }
  }

  Future<void> refresh() => load(forceRefresh: true);
}

// ═══════════════════════════════════════════════════════════════════════════
// Transactions
// ═══════════════════════════════════════════════════════════════════════════

abstract class TransactionState extends Equatable {
  const TransactionState();
}

class TransactionInitial extends TransactionState {
  const TransactionInitial();
  @override
  List get props => [];
}

class TransactionLoading extends TransactionState {
  final bool isPaginating;
  const TransactionLoading({this.isPaginating = false});
  @override
  List get props => [isPaginating];
}

class TransactionLoaded extends TransactionState {
  final List<TransactionModel> items;
  final bool hasMore;
  final int currentPage;
  final String filter;
  final bool isLoadingMore;
  const TransactionLoaded({
    required this.items,
    required this.hasMore,
    required this.currentPage,
    required this.filter,
    this.isLoadingMore = false,
  });
  @override
  List get props => [items, hasMore, currentPage, filter, isLoadingMore];

  TransactionLoaded copyWith({
    List<TransactionModel>? items,
    bool? hasMore,
    int? currentPage,
    String? filter,
    bool? isLoadingMore,
  }) =>
      TransactionLoaded(
        items: items ?? this.items,
        hasMore: hasMore ?? this.hasMore,
        currentPage: currentPage ?? this.currentPage,
        filter: filter ?? this.filter,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      );
}

class TransactionError extends TransactionState {
  final String message;
  const TransactionError(this.message);
  @override
  List get props => [message];
}

class TransactionSaving extends TransactionState {
  const TransactionSaving();
  @override
  List get props => [];
}

class TransactionSaved extends TransactionState {
  final TransactionModel transaction;
  const TransactionSaved(this.transaction);
  @override
  List get props => [transaction];
}

class TransactionCubit extends Cubit<TransactionState> {
  final TransactionRepository _repo;
  String _filter = 'all';
  String? _search;

  TransactionCubit()
      : _repo = ServiceLocator.instance.transactions,
        super(const TransactionInitial());

  Future<void> load({String filter = 'all', String? search}) async {
    _filter = filter;
    _search = search;
    emit(const TransactionLoading());
    try {
      final result =
          await _repo.getTransactions(filter: filter, search: search, page: 1);
      emit(TransactionLoaded(
        items: result.items,
        hasMore: result.hasMore,
        currentPage: 1,
        filter: filter,
      ));
    } catch (e) {
      emit(TransactionError(_msg(e)));
    }
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! TransactionLoaded ||
        !current.hasMore ||
        current.isLoadingMore) {
      return;
    }
    // Keep items on screen — never blank the list while paginating.
    emit(current.copyWith(isLoadingMore: true));
    try {
      final result = await _repo.getTransactions(
        filter: _filter,
        search: _search,
        page: current.currentPage + 1,
      );
      if (isClosed) return;
      emit(TransactionLoaded(
        items: [...current.items, ...result.items],
        hasMore: result.hasMore,
        currentPage: current.currentPage + 1,
        filter: _filter,
      ));
    } catch (e) {
      if (!isClosed) emit(current.copyWith(isLoadingMore: false));
    }
  }

  Future<void> applyFilter(String filter) =>
      load(filter: filter, search: _search);
  Future<void> search(String query) =>
      load(filter: _filter, search: query.isEmpty ? null : query);

  Future<void> createTransaction({
    required double amount,
    required String transactionType,
    required DateTime date,
    String? merchantName,
    String? description,
    String? categoryId,
    String? accountId,
    bool? isNeed,
    String? notes,
    String? incomeSource,
  }) async {
    emit(const TransactionSaving());
    try {
      final tx = await _repo.createTransaction(
        amount: amount,
        transactionType: transactionType,
        date: date,
        merchantName: merchantName,
        description: description,
        categoryId: categoryId,
        accountId: accountId,
        isNeed: isNeed,
        notes: notes,
        incomeSource: incomeSource,
      );
      emit(TransactionSaved(tx));
      // Reload to show new transaction at top
      await load(filter: _filter);
    } catch (e) {
      emit(TransactionError(_msg(e)));
    }
  }

  Future<void> deleteTransaction(String id) async {
    try {
      await _repo.deleteTransaction(id);
      await load(filter: _filter);
    } catch (e) {
      emit(TransactionError(_msg(e)));
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Goals
// ═══════════════════════════════════════════════════════════════════════════

abstract class GoalState extends Equatable {
  const GoalState();
}

class GoalInitial extends GoalState {
  const GoalInitial();
  @override
  List get props => [];
}

class GoalLoading extends GoalState {
  const GoalLoading();
  @override
  List get props => [];
}

class GoalLoaded extends GoalState {
  final List<SavingsGoalModel> goals;
  const GoalLoaded(this.goals);
  @override
  List get props => [goals];
}

class GoalError extends GoalState {
  final String message;
  const GoalError(this.message);
  @override
  List get props => [message];
}

class GoalCubit extends Cubit<GoalState> {
  final GoalRepository _repo;
  List<SavingsGoalModel> _cached = const [];

  GoalCubit()
      : _repo = ServiceLocator.instance.goals,
        super(const GoalInitial());

  Future<void> load({bool forceRefresh = false}) async {
    emit(const GoalLoading());
    try {
      final goals = await _repo.getGoals(forceRefresh: forceRefresh);
      _cached = goals;
      if (!isClosed) emit(GoalLoaded(goals));
    } catch (e) {
      if (!isClosed) emit(GoalError(_msg(e)));
    }
  }

  /// Returns an error message on failure; null on success. Does not wipe the
  /// list — form screens own saving UI.
  Future<String?> create({
    required String name,
    required double targetAmount,
    DateTime? targetDate,
    String? icon,
    String? color,
  }) async {
    try {
      await _repo.createGoal(
        name: name,
        targetAmount: targetAmount,
        targetDate: targetDate,
        icon: icon,
        color: color,
      );
      await load(forceRefresh: true);
      return null;
    } on DioException catch (e) {
      if (!isClosed && _cached.isNotEmpty) emit(GoalLoaded(_cached));
      return _goalError(e);
    } catch (e) {
      if (!isClosed && _cached.isNotEmpty) emit(GoalLoaded(_cached));
      return _msg(e);
    }
  }

  Future<String?> contribute(String id, double amount) async {
    try {
      await _repo.contribute(id, amount);
      await load(forceRefresh: true);
      return null;
    } on DioException catch (e) {
      if (!isClosed) emit(GoalLoaded(_cached));
      return _goalError(e);
    } catch (e) {
      if (!isClosed) emit(GoalLoaded(_cached));
      return _msg(e);
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _repo.deleteGoal(id);
      await load(forceRefresh: true);
      return null;
    } on DioException catch (e) {
      if (!isClosed) emit(GoalLoaded(_cached));
      return _goalError(e);
    } catch (e) {
      if (!isClosed) emit(GoalLoaded(_cached));
      return _msg(e);
    }
  }
}

String _goalError(DioException e) {
  final data = e.response?.data;
  if (data is Map && data['detail'] != null) {
    final detail = data['detail'].toString();
    if (detail.isNotEmpty && detail.length <= 200) return detail;
  }
  if (e.response?.statusCode == 403) {
    return 'Upgrade to Growth for unlimited goals.';
  }
  return _msg(e);
}

// ═══════════════════════════════════════════════════════════════════════════
// Bills
// ═══════════════════════════════════════════════════════════════════════════

abstract class BillState extends Equatable {
  const BillState();
}

class BillInitial extends BillState {
  const BillInitial();
  @override
  List get props => [];
}

class BillLoading extends BillState {
  const BillLoading();
  @override
  List get props => [];
}

class BillLoaded extends BillState {
  final List<BillModel> bills;
  final List<BillPaymentModel> payments;
  final List<BillWithStatus> billsWithStatus;
  final double totalMonthly;
  final int paidCount;
  final int overdueCount;

  const BillLoaded({
    required this.bills,
    required this.payments,
    required this.billsWithStatus,
    required this.totalMonthly,
    required this.paidCount,
    required this.overdueCount,
  });

  factory BillLoaded.from({
    required List<BillModel> bills,
    required List<BillPaymentModel> payments,
  }) {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    final byBillId = <String, BillPaymentModel>{
      for (final p in payments) p.billId: p,
    };
    final withStatus = bills.map((bill) {
      final day = bill.dueDay.clamp(1, lastDay);
      final dueDate = DateTime(now.year, now.month, day);
      final payment = byBillId[bill.id];
      final BillStatus status;
      if (payment?.isPaid == true) {
        status = BillStatus.paid;
      } else if (dueDate.isBefore(now)) {
        status = BillStatus.overdue;
      } else {
        status = BillStatus.unpaid;
      }
      return BillWithStatus(
        bill: bill,
        payment: payment,
        status: status,
        dueDate: dueDate,
        daysUntilDue: dueDate.difference(now).inDays,
      );
    }).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    return BillLoaded(
      bills: bills,
      payments: payments,
      billsWithStatus: withStatus,
      totalMonthly: bills.fold(0, (s, b) => s + (b.amount ?? 0)),
      paidCount: withStatus.where((b) => b.status == BillStatus.paid).length,
      overdueCount:
          withStatus.where((b) => b.status == BillStatus.overdue).length,
    );
  }

  @override
  List get props => [bills, payments, billsWithStatus];
}

class BillError extends BillState {
  final String message;
  const BillError(this.message);
  @override
  List get props => [message];
}

class BillWithStatus {
  final BillModel bill;
  final BillPaymentModel? payment;
  final BillStatus status;
  final DateTime dueDate;
  final int daysUntilDue;
  const BillWithStatus({
    required this.bill,
    this.payment,
    required this.status,
    required this.dueDate,
    required this.daysUntilDue,
  });
}

class BillCubit extends Cubit<BillState> {
  final BillRepository _repo;
  BillCubit()
      : _repo = ServiceLocator.instance.bills,
        super(const BillInitial());

  List<BillModel> _cachedBills = const [];
  List<BillPaymentModel> _cachedPayments = const [];

  Future<void> load({bool forceRefresh = false}) async {
    emit(const BillLoading());
    try {
      final results = await Future.wait([
        _repo.getBills(forceRefresh: forceRefresh),
        _repo.getPayments(),
      ]);
      _cachedBills = results[0] as List<BillModel>;
      _cachedPayments = results[1] as List<BillPaymentModel>;
      if (!isClosed) {
        emit(BillLoaded.from(bills: _cachedBills, payments: _cachedPayments));
      }
    } catch (e) {
      if (!isClosed) emit(BillError(_msg(e)));
    }
  }

  /// Returns error message on failure; null on success.
  Future<String?> create({
    required String name,
    double? amount,
    required int dueDay,
    bool isAutopay = false,
  }) async {
    try {
      await _repo.createBill(
        name: name,
        amount: amount,
        dueDay: dueDay,
        isAutopay: isAutopay,
      );
      await load(forceRefresh: true);
      return null;
    } on DioException catch (e) {
      if (!isClosed && _cachedBills.isNotEmpty) {
        emit(BillLoaded.from(bills: _cachedBills, payments: _cachedPayments));
      }
      return _billError(e);
    } catch (e) {
      if (!isClosed && _cachedBills.isNotEmpty) {
        emit(BillLoaded.from(bills: _cachedBills, payments: _cachedPayments));
      }
      return _msg(e);
    }
  }

  Future<String?> markPaid(String billId, {double? amountPaid}) async {
    try {
      await _repo.markPaid(billId, amountPaid: amountPaid);
      await load(forceRefresh: true);
      return null;
    } on DioException catch (e) {
      if (!isClosed) {
        emit(BillLoaded.from(bills: _cachedBills, payments: _cachedPayments));
      }
      return _billError(e);
    } catch (e) {
      if (!isClosed) {
        emit(BillLoaded.from(bills: _cachedBills, payments: _cachedPayments));
      }
      return _msg(e);
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _repo.deleteBill(id);
      await load(forceRefresh: true);
      return null;
    } on DioException catch (e) {
      if (!isClosed) {
        emit(BillLoaded.from(bills: _cachedBills, payments: _cachedPayments));
      }
      return _billError(e);
    } catch (e) {
      if (!isClosed) {
        emit(BillLoaded.from(bills: _cachedBills, payments: _cachedPayments));
      }
      return _msg(e);
    }
  }
}

String _billError(DioException e) {
  final data = e.response?.data;
  if (data is Map && data['detail'] != null) {
    final detail = data['detail'].toString();
    if (detail.isNotEmpty && detail.length <= 200) return detail;
  }
  if (e.response?.statusCode == 403) {
    return 'Upgrade to Growth for unlimited bills.';
  }
  return _msg(e);
}

// ═══════════════════════════════════════════════════════════════════════════
// Insights
// ═══════════════════════════════════════════════════════════════════════════

abstract class InsightState extends Equatable {
  const InsightState();
}

class InsightInitial extends InsightState {
  const InsightInitial();
  @override
  List get props => [];
}

class InsightLoading extends InsightState {
  const InsightLoading();
  @override
  List get props => [];
}

class InsightLoaded extends InsightState {
  final InsightModel insight;
  const InsightLoaded(this.insight);
  @override
  List get props => [insight];
}

class InsightError extends InsightState {
  final String message;
  const InsightError(this.message);
  @override
  List get props => [message];
}

class InsightUpgradeRequired extends InsightState {
  const InsightUpgradeRequired();
  @override
  List get props => [];
}

class InsightCubit extends Cubit<InsightState> {
  final InsightRepository _repo;
  InsightCubit()
      : _repo = ServiceLocator.instance.insights,
        super(const InsightInitial());

  /// Skip the API when the client already knows this tier cannot fetch insights.
  void requireUpgrade() => emit(const InsightUpgradeRequired());

  Future<void> load({int? year, int? month}) async {
    final now = DateTime.now();
    emit(const InsightLoading());
    try {
      final insight = await _repo.getMonthlyInsight(
        year: year ?? now.year,
        month: month ?? now.month,
      );
      emit(InsightLoaded(insight));
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        emit(const InsightUpgradeRequired());
        return;
      }
      emit(InsightError(_friendlyInsightError(e)));
    } catch (e) {
      emit(InsightError(_msg(e)));
    }
  }

  Future<void> submitFeedback(bool thumbsUp) async {
    final current = state;
    if (current is! InsightLoaded) return;
    try {
      final now = DateTime.now();
      await _repo.submitFeedback(now.year, now.month, thumbsUp);
      // Optimistically update the UI
      final updated = _cloneWithFeedback(current.insight, thumbsUp);
      emit(InsightLoaded(updated));
    } catch (_) {}
  }

  InsightModel _cloneWithFeedback(InsightModel m, bool thumbsUp) =>
      InsightModel(
        id: m.id,
        periodKey: m.periodKey,
        summary: m.summary,
        insights: m.insights,
        recommendations: m.recommendations,
        thumbsUp: thumbsUp,
        generatedAt: m.generatedAt,
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// User / Profile
// ═══════════════════════════════════════════════════════════════════════════

abstract class UserState extends Equatable {
  const UserState();
}

class UserInitial extends UserState {
  const UserInitial();
  @override
  List get props => [];
}

class UserLoading extends UserState {
  const UserLoading();
  @override
  List get props => [];
}

class UserLoaded extends UserState {
  final UserModel user;
  const UserLoaded(this.user);
  @override
  List get props => [user];
}

class UserError extends UserState {
  final String message;
  const UserError(this.message);
  @override
  List get props => [message];
}

class UserCubit extends Cubit<UserState> {
  final UserRepository _repo;
  UserCubit()
      : _repo = ServiceLocator.instance.users,
        super(const UserInitial());

  Future<void> load({bool forceRefresh = false}) async {
    emit(const UserLoading());
    try {
      final user = await _repo.getMe(forceRefresh: forceRefresh);
      emit(UserLoaded(user));
    } catch (e) {
      emit(UserError(_msg(e)));
    }
  }

  Future<void> updateFirebaseToken(String token) async {
    try {
      await _repo.updateMe({'firebase_token': token});
    } catch (_) {}
  }

  Future<UserModel?> updateProfile(Map<String, dynamic> data) async {
    try {
      final user = await _repo.updateMe(data);
      emit(UserLoaded(user));
      return user;
    } catch (e) {
      emit(UserError(_msg(e)));
      return null;
    }
  }

  Future<UserModel?> completeOnboarding(Map<String, dynamic> data) async {
    emit(const UserLoading());
    try {
      final user = await _repo.completeOnboarding(data);
      emit(UserLoaded(user));
      return user;
    } catch (e) {
      emit(UserError(_msg(e)));
      return null;
    }
  }

  Future<bool> deleteAccount() async {
    try {
      await _repo.deleteAccount();
      emit(const UserInitial());
      return true;
    } catch (e) {
      emit(UserError(_msg(e)));
      return false;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Recurring subscriptions (Plaid-detected)
// ═══════════════════════════════════════════════════════════════════════════

abstract class RecurringState extends Equatable {
  const RecurringState();
  @override
  List get props => [];
}

class RecurringInitial extends RecurringState {
  const RecurringInitial();
}

class RecurringLoading extends RecurringState {
  const RecurringLoading();
}

class RecurringLoaded extends RecurringState {
  final RecurringSubscriptionList data;
  const RecurringLoaded(this.data);
  @override
  List get props => [data];
}

class RecurringUpgradeRequired extends RecurringState {
  const RecurringUpgradeRequired();
}

class RecurringError extends RecurringState {
  final String message;
  const RecurringError(this.message);
  @override
  List get props => [message];
}

class RecurringCubit extends Cubit<RecurringState> {
  RecurringCubit() : super(const RecurringInitial());

  Future<void> load({String status = 'active'}) async {
    emit(const RecurringLoading());
    try {
      final data = await ServiceLocator.instance.api
          .getRecurringSubscriptions(status: status);
      emit(RecurringLoaded(data));
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        emit(const RecurringUpgradeRequired());
        return;
      }
      emit(RecurringError(_msg(e)));
    } catch (e) {
      emit(RecurringError(_msg(e)));
    }
  }

  Future<void> detect() async {
    try {
      await ServiceLocator.instance.api.detectRecurringSubscriptions();
      await load();
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        emit(const RecurringUpgradeRequired());
        return;
      }
      emit(RecurringError(_msg(e)));
    } catch (e) {
      emit(RecurringError(_msg(e)));
    }
  }

  Future<void> setStatus(String id, String status) async {
    try {
      await ServiceLocator.instance.api
          .updateRecurringSubscription(id, {'status': status});
      await load();
    } catch (e) {
      emit(RecurringError(_msg(e)));
    }
  }

  Future<void> dismiss(String id) async {
    try {
      await ServiceLocator.instance.api.dismissRecurringSubscription(id);
      await load();
    } catch (e) {
      emit(RecurringError(_msg(e)));
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Debt payoff (Pro)
// ═══════════════════════════════════════════════════════════════════════════

abstract class DebtState extends Equatable {
  const DebtState();
}

class DebtInitial extends DebtState {
  const DebtInitial();
  @override
  List get props => [];
}

class DebtLoading extends DebtState {
  const DebtLoading();
  @override
  List get props => [];
}

class DebtLoaded extends DebtState {
  final DebtPlanModel? plan;
  const DebtLoaded(this.plan);
  @override
  List get props => [plan];
}

class DebtError extends DebtState {
  final String message;
  const DebtError(this.message);
  @override
  List get props => [message];
}

class DebtCubit extends Cubit<DebtState> {
  final DebtRepository _repo;

  DebtCubit()
      : _repo = ServiceLocator.instance.debt,
        super(const DebtInitial());

  Future<void> load({bool forceRefresh = false}) async {
    emit(const DebtLoading());
    try {
      final plan = await _repo.getPlan(forceRefresh: forceRefresh);
      if (!isClosed) emit(DebtLoaded(plan));
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        if (!isClosed) {
          emit(const DebtError('Debt payoff plans require Pro.'));
        }
        return;
      }
      if (!isClosed) emit(DebtError(_msg(e)));
    } catch (e) {
      if (!isClosed) emit(DebtError(_msg(e)));
    }
  }

  Future<String?> generate({
    required String strategy,
    required double monthlyExtraPayment,
  }) async {
    try {
      final plan = await _repo.generate(
        strategy: strategy,
        monthlyExtraPayment: monthlyExtraPayment,
      );
      if (!isClosed) emit(DebtLoaded(plan));
      return null;
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['detail'] != null) {
        return data['detail'].toString();
      }
      if (e.response?.statusCode == 403) {
        return 'Debt payoff plans require Pro.';
      }
      return _msg(e);
    } catch (e) {
      return _msg(e);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper — extract a readable message from any error
// ─────────────────────────────────────────────────────────────────────────────

String _msg(Object e) {
  if (e is DioException) return _friendlyInsightError(e);
  return 'Something went wrong. Try again.';
}

String _friendlyInsightError(DioException e) {
  final status = e.response?.statusCode;
  if (status != null && status >= 500) {
    return 'Couldn’t load this right now. Try again shortly.';
  }
  if (e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.connectionError) {
    return 'Check your connection and try again.';
  }
  return 'Couldn’t load this. Try again.';
}
