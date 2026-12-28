#set( $symbol_pound = '#' )
#set( $symbol_dollar = '$' )
#set( $symbol_escape = '\' )
package ${package}.domain.verification.repository;

import java.util.List;

public interface VerificationRepository {

    String writeAndReadMarker(String key, String marker);

    List<String> findOrderIds(String userId);
}
