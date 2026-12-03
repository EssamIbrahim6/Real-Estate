import '../../../../core/utils/typedefs.dart';
import '../../../estate/domain/entities/estate_entity.dart';
import '../entities/search_filter.dart';
import '../entities/smart_search_criteria.dart';

abstract class SearchRepository {
  ResultFuture<List<EstateEntity>> search(SearchFilter filter);

  ResultFuture<SmartSearchCriteria> parseSmartQuery(String query) async =>
      throw UnimplementedError('parseSmartQuery is not implemented');
}
