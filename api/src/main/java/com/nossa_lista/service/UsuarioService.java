package com.nossa_lista.service;

import com.nossa_lista.domain.Usuario;
import com.nossa_lista.exception.RegraDeNegocioException;
import com.nossa_lista.repository.UsuarioRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.Set;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class UsuarioService {

    private static final Set<String> CONTENT_TYPES_PERMITIDOS = Set.of("image/jpeg", "image/png", "image/webp", "image/jpg");

    private final UsuarioRepository usuarioRepository;

    @Value("${app.upload.dir}")
    private String uploadDir;

    @Value("${app.upload.url-base}")
    private String urlBase;

    @Transactional
    public Usuario atualizarAvatar(Usuario usuarioAtual, MultipartFile arquivo) {
        if (arquivo == null || arquivo.isEmpty()) {
            throw new RegraDeNegocioException("Envie um arquivo de imagem.");
        }
        String contentType = arquivo.getContentType();
        if (contentType == null || !CONTENT_TYPES_PERMITIDOS.contains(contentType)) {
            throw new RegraDeNegocioException("Formato de imagem não suportado. Envie um JPEG, PNG ou WEBP.");
        }

        String extensao = switch (contentType) {
            case "image/png" -> ".png";
            case "image/webp" -> ".webp";
            case "image/jpg" -> ".jpg";
            default -> ".jpg";
        };
        String nomeArquivo = "usuario-" + usuarioAtual.getId() + "-" + UUID.randomUUID() + extensao;

        try {
            Path destino = Path.of(uploadDir, "avatars");
            Files.createDirectories(destino);
            Files.copy(arquivo.getInputStream(), destino.resolve(nomeArquivo), StandardCopyOption.REPLACE_EXISTING);
        } catch (IOException ex) {
            throw new UncheckedIOException("Falha ao salvar a imagem enviada.", ex);
        }

        String avatarAntigo = usuarioAtual.getAvatarUrl();
        usuarioAtual.setAvatarUrl(urlBase + "/avatars/" + nomeArquivo);
        Usuario salvo = usuarioRepository.save(usuarioAtual);

        removerArquivoAntigo(avatarAntigo);
        return salvo;
    }

    /** Melhor esforço: se o arquivo antigo não puder ser removido, não impede a troca de avatar. */
    private void removerArquivoAntigo(String avatarUrlAntigo) {
        if (!StringUtils.hasText(avatarUrlAntigo) || !avatarUrlAntigo.startsWith(urlBase)) {
            return;
        }
        String nomeArquivo = avatarUrlAntigo.substring(avatarUrlAntigo.lastIndexOf('/') + 1);
        try {
            Files.deleteIfExists(Path.of(uploadDir, "avatars", nomeArquivo));
        } catch (IOException ignored) {
            // Best-effort - arquivo órfão não afeta o funcionamento do app.
        }
    }
}
