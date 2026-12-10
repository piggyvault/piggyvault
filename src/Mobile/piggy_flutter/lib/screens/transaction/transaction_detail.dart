import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/transaction/transaction.dart';
import 'package:piggy_flutter/blocs/transaction_comments/bloc.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/models/models.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:piggy_flutter/screens/transaction/transaction_form.dart';
import 'package:piggy_flutter/utils/common.dart';

/// A transaction's details and comments; its creator may edit, copy or
/// delete it.
class TransactionDetailPage extends StatefulWidget {
  final TransactionDetailBloc transactionDetailBloc;
  final Transaction? transaction;

  const TransactionDetailPage({
    super.key,
    this.transaction,
    required this.transactionDetailBloc,
  });

  @override
  TransactionDetailPageState createState() {
    return TransactionDetailPageState();
  }
}

class TransactionDetailPageState extends State<TransactionDetailPage> {
  static final DateFormat _formatter = DateFormat("EEE, MMM d, ''yy");
  static final DateFormat _commentTimeFormatter = DateFormat(
    "h:mm a, EEE, MMM d, ''yy",
  );
  final TextEditingController _commentController = TextEditingController();
  late final TransactionCommentsBloc transactionCommentsBloc =
      TransactionCommentsBloc(
        transactionRepository: RepositoryProvider.of<TransactionRepository>(
          context,
        ),
      );
  bool _deleting = false;

  Transaction get _transaction => widget.transaction!;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    unawaited(transactionCommentsBloc.close());
    super.dispose();
  }

  void _loadComments() => transactionCommentsBloc.add(
    LoadTransactionComments(transactionId: _transaction.id!),
  );

  void _postComment() {
    final String comment = _commentController.text.trim();
    if (comment.isEmpty) {
      return;
    }
    transactionCommentsBloc.add(
      PostTransactionComment(transactionId: _transaction.id!, comment: comment),
    );
    _commentController.clear();
  }

  void _openForm({required String title, bool isCopy = false}) {
    unawaited(
      Navigator.push(
        context,
        transactionFormRoute<DismissDialogAction>(
          builder: (BuildContext context) => TransactionFormPage(
            transactionsBloc: BlocProvider.of<TransactionBloc>(context),
            transaction: _transaction,
            title: title,
            isCopy: isCopy,
          ),
        ),
      ),
    );
  }

  Future<void> _delete() async {
    final bool confirmed = await PiggyConfirmDialog.show(
      context,
      title: 'Delete transaction?',
      message:
          'Are you sure you want to delete transaction '
          '"${_transaction.description ?? ''}" of '
          '${_transaction.amount.toMoney()}'
          '${_transaction.accountCurrencySymbol ?? ''}?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _deleting = true);
    widget.transactionDetailBloc.add(
      DeleteTransaction(transactionId: _transaction.id!),
    );
  }

  void _onDetailState(BuildContext context, TransactionDetailState state) {
    if (state is TransactionDeleted) {
      setState(() => _deleting = false);
      PiggyToast.show(
        context,
        message: 'Transaction deleted',
        type: PiggyToastType.success,
      );
      Navigator.of(context).pop();
    } else if (state is TransactionDetailError) {
      setState(() => _deleting = false);
      PiggyToast.show(
        context,
        message: 'The transaction could not be deleted',
        type: PiggyToastType.error,
      );
    }
  }

  /// Same rule as before: only the creator may edit, copy or delete.
  bool _isOwner(AuthState auth) =>
      auth is AuthAuthenticated &&
      _transaction.creatorUserName == auth.user?.userName;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    return BlocListener<TransactionDetailBloc, TransactionDetailState>(
      bloc: widget.transactionDetailBloc,
      listenWhen: (_, _) => _deleting,
      listener: _onDetailState,
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (BuildContext context, AuthState auth) => PiggyScaffold(
          title: 'Transaction Details',
          largeTitle: false,
          actions: <Widget>[
            if (_isOwner(auth)) ...<Widget>[
              PiggyIconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Edit transaction',
                onPressed: () => _openForm(title: 'Edit Transaction'),
              ),
              PiggyIconButton(
                icon: const Icon(Icons.content_copy),
                tooltip: 'Copy transaction',
                onPressed: () =>
                    _openForm(title: 'Copy Transaction', isCopy: true),
              ),
              PiggyIconButton(
                icon: _deleting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_forever),
                tooltip: 'Delete transaction',
                onPressed: _deleting ? null : _delete,
              ),
            ],
          ],
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.all(tokens.spacing.l),
              sliver: SliverList.list(
                children: <Widget>[
                  PiggyEntrance(child: _detailsCard(context)),
                  SizedBox(height: tokens.spacing.xl),
                  Semantics(
                    header: true,
                    child: Text(
                      'Comments',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  SizedBox(height: tokens.spacing.m),
                  _commentInput(context),
                  SizedBox(height: tokens.spacing.m),
                  _comments(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailsCard(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final double amount = _transaction.amount ?? 0;
    final PiggyAmountType type = PiggyAmountText.typeForValue(amount);
    final Color accent = PiggyAmountText.colorFor(context, type);
    final String? time = _transaction.transactionTime;
    final DateTime? parsedTime = time == null ? null : DateTime.tryParse(time);

    return PiggyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  getIconOrDefault(_transaction.categoryIcon),
                  color: accent,
                ),
              ),
              SizedBox(width: tokens.spacing.m),
              Expanded(
                child: Text(
                  _transaction.categoryName ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: tokens.spacing.l),
          PiggyAmountText(
            '${amount.toMoney()} ${_transaction.accountCurrencySymbol ?? ''}',
            type: type,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (_transaction.description?.isNotEmpty ?? false) ...<Widget>[
            SizedBox(height: tokens.spacing.s),
            Text(
              _transaction.description!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge,
            ),
          ],
          SizedBox(height: tokens.spacing.m),
          const Divider(),
          _detailRow(
            context,
            Icons.access_time,
            'Date',
            parsedTime == null ? '' : _formatter.format(parsedTime),
          ),
          _detailRow(
            context,
            Icons.account_balance_wallet,
            'Account',
            _transaction.accountName ?? '',
          ),
          _detailRow(
            context,
            Icons.account_circle,
            'Created by',
            _transaction.creatorUserName ?? '',
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: tokens.spacing.s),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
            SizedBox(width: tokens.spacing.m),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(width: tokens.spacing.m),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _commentInput(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    return PiggyCard(
      padding: EdgeInsets.fromLTRB(
        tokens.spacing.l,
        tokens.spacing.s,
        tokens.spacing.s,
        tokens.spacing.s,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: PiggyTextField(
              controller: _commentController,
              label: 'Write a comment...',
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _postComment(),
            ),
          ),
          SizedBox(width: tokens.spacing.s),
          PiggyButton(
            onPressed: _postComment,
            label: 'Post comment',
            style: PiggyButtonStyle.quiet,
            height: 40,
            padding: EdgeInsets.symmetric(horizontal: tokens.spacing.s),
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  Widget _comments(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return BlocBuilder<TransactionCommentsBloc, TransactionCommentsState>(
      bloc: transactionCommentsBloc,
      builder: (BuildContext context, TransactionCommentsState state) {
        if (state is TransactionCommentsError) {
          return PiggyErrorState(
            message: 'Comments could not be loaded.',
            onRetry: _loadComments,
          );
        }
        if (state is! TransactionCommentsLoaded) {
          return PiggySkeleton(child: _commentCard(context, _placeholder));
        }
        if (state.comments.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.spacing.s),
            child: Text(
              'No comments yet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final TransactionComment comment in state.comments)
              Padding(
                padding: EdgeInsets.only(bottom: tokens.spacing.s),
                child: _commentCard(context, comment),
              ),
          ],
        );
      },
    );
  }

  static final TransactionComment _placeholder = TransactionComment(
    content: 'Comment text placeholder',
    creatorUserName: 'Member',
  );

  Widget _commentCard(BuildContext context, TransactionComment comment) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final DateTime? created = comment.creationTime == null
        ? null
        : DateTime.tryParse(comment.creationTime!);
    final String author = comment.creatorUserName ?? '';
    return PiggyCard(
      padding: EdgeInsets.all(tokens.spacing.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 18,
            backgroundColor: theme.colorScheme.primaryContainer,
            foregroundColor: theme.colorScheme.onPrimaryContainer,
            child: Text(author.isEmpty ? '?' : author[0].toUpperCase()),
          ),
          SizedBox(width: tokens.spacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  author,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (created != null)
                  Text(
                    _commentTimeFormatter.format(created),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                SizedBox(height: tokens.spacing.xs),
                Text(comment.content ?? '', style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
