import 'package:cloud_firestore/cloud_firestore.dart';

class PaginationState {
  final DocumentSnapshot? lastDocument;
  final bool hasMore;
  final bool isFetching;

  const PaginationState({
    this.lastDocument,
    this.hasMore = true,
    this.isFetching = false,
  });

  PaginationState copyWith({
    DocumentSnapshot? lastDocument,
    bool? hasMore,
    bool? isFetching,
  }) {
    return PaginationState(
      lastDocument: lastDocument ?? this.lastDocument,
      hasMore: hasMore ?? this.hasMore,
      isFetching: isFetching ?? this.isFetching,
    );
  }
}
