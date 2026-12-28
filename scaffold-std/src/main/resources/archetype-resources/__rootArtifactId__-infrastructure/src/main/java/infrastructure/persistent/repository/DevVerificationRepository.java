#set( $symbol_pound = '#' )
#set( $symbol_dollar = '$' )
#set( $symbol_escape = '\' )
package ${package}.infrastructure.persistent.repository;

import lombok.RequiredArgsConstructor;
import ${package}.domain.verification.repository.VerificationRepository;
import ${package}.infrastructure.persistent.dao.IUserOrderDao;
import ${package}.infrastructure.persistent.po.UserOrderPO;
import ${package}.infrastructure.redis.IRedisService;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Repository;

import java.time.Duration;
import java.util.List;

@Profile("dev")
@Repository
@RequiredArgsConstructor
public class DevVerificationRepository implements VerificationRepository {

    private final IRedisService redis;
    private final IUserOrderDao orders;

    @Override
    public String writeAndReadMarker(String key, String marker) {
        redis.setValue(key, marker, Duration.ofMinutes(5).toMillis());
        return redis.getValue(key);
    }

    @Override
    public List<String> findOrderIds(String userId) {
        return orders.selectByUserId(userId).stream().map(UserOrderPO::getOrderId).toList();
    }
}
