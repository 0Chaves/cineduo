package com.nossa_lista.service;

import com.nossa_lista.domain.Usuario;
import com.nossa_lista.exception.RegraDeNegocioException;
import com.nossa_lista.repository.UsuarioRepository;
import jakarta.annotation.PostConstruct;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class UsuarioService {

    private final UsuarioRepository usuarioRepository;

    @Value("${app.upload.dir}")
    private String uploadDir;

    @Value("${app.upload.url-base}")
    private String urlBase;

    /**
     * Falha rápido no boot em vez de salvar URLs de avatar quebradas em
     * silêncio: se DOMAIN (docker-compose.yml) já vier com "http(s)://"
     * embutido, o "https://" que o compose prefixa na frente duplica o
     * esquema (ex: "https://https://dominio/..."), que nenhum cliente
     * consegue carregar.
     */
    @PostConstruct
    void validarUrlBase() {
        if (urlBase.matches("^https?://https?://.*")) {
            throw new IllegalStateException("app.upload.url-base com esquema duplicado (\"" + urlBase
                    + "\"): a variável DOMAIN já inclui \"http(s)://\" - defina DOMAIN só com o host, sem esquema "
                    + "(ex: cineduo.duckdns.org).");
        }
    }

    @Transactional
    public Usuario atualizarAvatar(Usuario usuarioAtual, MultipartFile arquivo) {
        if (arquivo == null || arquivo.isEmpty()) {
            throw new RegraDeNegocioException("Envie um arquivo de imagem.");
        }
        String extensao = detectarExtensao(arquivo);
        if (extensao == null) {
            throw new RegraDeNegocioException("Formato de imagem não suportado. Envie um JPEG, PNG ou WEBP.");
        }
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

    /**
     * Identifica o formato pelos primeiros bytes do arquivo (JPEG, PNG ou
     * WEBP), ignorando o Content-Type declarado pelo cliente. O tipo declarado
     * não é confiável: o app mobile manda `application/octet-stream` quando o
     * arquivo escolhido na galeria não tem extensão reconhecível (comum no
     * cache do image_picker), e um cliente mal-intencionado poderia declarar
     * `image/png` para qualquer conteúdo. Devolve null se não for uma das três.
     */
    private String detectarExtensao(MultipartFile arquivo) {
        byte[] inicio = new byte[12];
        int lidos;
        try (InputStream in = arquivo.getInputStream()) {
            lidos = in.readNBytes(inicio, 0, inicio.length);
        } catch (IOException ex) {
            throw new UncheckedIOException("Falha ao ler a imagem enviada.", ex);
        }
        if (lidos >= 3 && (inicio[0] & 0xFF) == 0xFF && (inicio[1] & 0xFF) == 0xD8 && (inicio[2] & 0xFF) == 0xFF) {
            return ".jpg";
        }
        if (lidos >= 8 && (inicio[0] & 0xFF) == 0x89 && inicio[1] == 'P' && inicio[2] == 'N' && inicio[3] == 'G'
                && inicio[4] == 0x0D && inicio[5] == 0x0A && inicio[6] == 0x1A && inicio[7] == 0x0A) {
            return ".png";
        }
        if (lidos >= 12 && inicio[0] == 'R' && inicio[1] == 'I' && inicio[2] == 'F' && inicio[3] == 'F'
                && inicio[8] == 'W' && inicio[9] == 'E' && inicio[10] == 'B' && inicio[11] == 'P') {
            return ".webp";
        }
        return null;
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
