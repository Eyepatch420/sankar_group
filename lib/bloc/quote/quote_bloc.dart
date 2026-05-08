import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../models/quote_model.dart';
import '../../services/quote_service.dart';

part 'quote_event.dart';
part 'quote_state.dart';

class QuoteBloc extends Bloc<QuoteEvent, QuoteState> {
  final QuoteService _quoteService;

  QuoteBloc({required QuoteService quoteService})
      : _quoteService = quoteService,
        super(const QuoteInitial()) {
    on<QuoteFetchRequested>(_onFetchRequested);
  }

  Future<void> _onFetchRequested(
    QuoteFetchRequested event,
    Emitter<QuoteState> emit,
  ) async {
    emit(const QuoteLoading());

    // Show cached first
    final cached = _quoteService.getCachedQuote();
    if (cached != null) {
      emit(QuoteLoaded(quote: cached));
    }

    try {
      final quote = await _quoteService.fetchQuote();
      emit(QuoteLoaded(quote: quote));
    } catch (e) {
      if (state is! QuoteLoaded) {
        emit(QuoteError(message: e.toString()));
      }
    }
  }
}
