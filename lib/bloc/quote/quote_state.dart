part of 'quote_bloc.dart';

abstract class QuoteState extends Equatable {
  const QuoteState();
  @override
  List<Object?> get props => [];
}

class QuoteInitial extends QuoteState {
  const QuoteInitial();
}

class QuoteLoading extends QuoteState {
  const QuoteLoading();
}

class QuoteLoaded extends QuoteState {
  final QuoteModel quote;
  const QuoteLoaded({required this.quote});

  @override
  List<Object?> get props => [quote.content];
}

class QuoteError extends QuoteState {
  final String message;
  const QuoteError({required this.message});

  @override
  List<Object?> get props => [message];
}
