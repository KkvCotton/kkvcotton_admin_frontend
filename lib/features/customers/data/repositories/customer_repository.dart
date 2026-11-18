import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/features/customers/data/models/customer_model.dart';

abstract class CustomerRepository {
  Future<PagedResponse<CustomerModel>> getCustomers({
    String? search,
    int page = 0,
    int size = 10,
  });

  Future<CustomerModel> getCustomerById(int id);
  Future<CustomerModel> toggleCustomerStatus(int id, bool active);
}

class CustomerRepositoryImpl implements CustomerRepository {
  final ApiClient _apiClient;

  CustomerRepositoryImpl(this._apiClient);

  @override
  Future<PagedResponse<CustomerModel>> getCustomers({
    String? search,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (search != null && search.isNotEmpty) params['search'] = search;

    final response = await _apiClient.getPaged<CustomerModel>(
      ApiEndpoints.customers,
      queryParameters: params,
      fromJsonItem: (item) => CustomerModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<CustomerModel> getCustomerById(int id) async {
    final response = await _apiClient.get<CustomerModel>(
      ApiEndpoints.customer(id),
      fromJson: (data) => CustomerModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<CustomerModel> toggleCustomerStatus(int id, bool active) async {
    final response = await _apiClient.patch<CustomerModel>(
      ApiEndpoints.customerStatus(id),
      queryParameters: {'active': active},
      fromJson: (res) => CustomerModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }
}
