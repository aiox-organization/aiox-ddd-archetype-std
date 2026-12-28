#set( $symbol_pound = '#' )
#set( $symbol_dollar = '$' )
#set( $symbol_escape = '\' )
package ${package}.trigger.http;

import lombok.RequiredArgsConstructor;
import ${package}.domain.verification.repository.VerificationRepository;
import org.springframework.context.annotation.Profile;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@Profile("dev")
@RestController
@RequestMapping("/verify")
@RequiredArgsConstructor
public class VerificationController {

    private final VerificationRepository repository;

    @PostMapping("/redis")
    public RedisResult verifyRedis() {
        String marker = UUID.randomUUID().toString();
        String key = "verification:redis:" + marker;
        String value = repository.writeAndReadMarker(key, marker);
        if (!marker.equals(value)) {
            throw new IllegalStateException("Redis returned a different marker");
        }
        return new RedisResult(key, value);
    }

    @GetMapping("/orders/{userId}")
    public List<String> findOrderIds(@PathVariable String userId) {
        return repository.findOrderIds(userId);
    }

    public record RedisResult(String key, String value) {}
}
