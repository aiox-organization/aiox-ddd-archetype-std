package dev.aiox.domain.verification.repository;

import java.util.List;

public interface VerificationRepository {

    String writeAndReadMarker(String key, String marker);

    List<String> findOrderIds(String userId);
}
