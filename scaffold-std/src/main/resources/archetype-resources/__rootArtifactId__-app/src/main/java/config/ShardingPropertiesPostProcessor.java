package ${package}.config;

import org.springframework.boot.EnvironmentPostProcessor;
import org.springframework.boot.SpringApplication;
import org.springframework.core.Ordered;
import org.springframework.core.env.ConfigurableEnvironment;

import java.util.ArrayList;
import java.util.List;

/**
 * sharding-jdbc 的 YAML 读不到 Spring 配置，这里把数据库连接参数写入系统属性（placeholder-type=system_props）。
 * 取值顺序与 Spring 一致：-D 参数、环境变量、docs/dev-ops/environment/.env。
 * <p>
 * sharding-jdbc 遇到未设置的占位符不会报错，而是按原文连接，所以必填项列在 app.sharding.required-properties 中，缺少时直接启动失败。
 *
 * @author cc
 */
public class ShardingPropertiesPostProcessor implements EnvironmentPostProcessor, Ordered {

    private static final String[] KEYS = {"APP_DB_HOST", "APP_DB_PORT", "APP_DB_USER", "APP_DB_PASSWORD"};

    @Override
    public void postProcessEnvironment(ConfigurableEnvironment environment, SpringApplication application) {
        String[] required = environment.getProperty("app.sharding.required-properties", String[].class, new String[0]);
        List<String> missing = new ArrayList<>();
        for (String key : required) {
            String value = environment.getProperty(key.trim());
            if (value == null || value.isBlank()) {
                missing.add(key.trim());
            }
        }
        if (!missing.isEmpty()) {
            throw new IllegalStateException("缺少数据库连接配置，请设置环境变量：" + String.join(", ", missing));
        }

        for (String key : KEYS) {
            String value = environment.getProperty(key);
            if (value != null) {
                System.setProperty(key, value);
            }
        }
    }

    /** 排在配置文件（含 .env）加载之后 */
    @Override
    public int getOrder() {
        return Ordered.LOWEST_PRECEDENCE;
    }

}
