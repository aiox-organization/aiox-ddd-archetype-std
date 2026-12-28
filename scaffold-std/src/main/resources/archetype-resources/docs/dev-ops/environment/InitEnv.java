import java.io.IOException;
import java.nio.file.FileAlreadyExistsException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermissions;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.HexFormat;
import java.util.regex.Pattern;

// 在 environment 目录执行 java InitEnv.java。只生成新文件，避免误轮换账号。
public class InitEnv {
    public static void main(String[] args) throws IOException {
        Path target = Path.of(".env");
        String template = Files.readString(Path.of(".env.example"));
        SecureRandom random = new SecureRandom();
        String config = Pattern.compile("(?m)^([A-Z_]+_PASSWORD|NACOS_AUTH_IDENTITY_VALUE|NACOS_AUTH_TOKEN)=$")
                .matcher(template)
                .replaceAll(match -> {
                    // Nacos 的 JWT 密钥要求 Base64，原文不少于 32 字节
                    boolean token = match.group(1).equals("NACOS_AUTH_TOKEN");
                    byte[] bytes = new byte[token ? 48 : 24];
                    random.nextBytes(bytes);
                    return match.group() + (token ? Base64.getEncoder().encodeToString(bytes)
                            : HexFormat.of().formatHex(bytes));
                });

        try {
            if (target.getFileSystem().supportedFileAttributeViews().contains("posix")) {
                Files.createFile(target, PosixFilePermissions.asFileAttribute(
                        PosixFilePermissions.fromString("rw-------")));
            } else {
                Files.createFile(target);
            }
        } catch (FileAlreadyExistsException e) {
            System.out.println("Kept existing .env. Check .env.example for any new variables.");
            return;
        }
        Files.writeString(target, config);
        System.out.println("Created .env with separate random passwords.");
    }
}
