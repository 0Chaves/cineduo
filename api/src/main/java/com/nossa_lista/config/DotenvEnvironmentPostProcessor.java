package com.nossa_lista.config;

import org.springframework.boot.EnvironmentPostProcessor;
import org.springframework.boot.SpringApplication;
import org.springframework.core.env.ConfigurableEnvironment;
import org.springframework.core.env.MapPropertySource;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Carrega um arquivo .env (raiz do projeto, formato CHAVE=VALOR) para dentro do
 * Environment do Spring - o Spring Boot não faz isso nativamente. Registrado via
 * META-INF/spring.factories porque roda antes do ApplicationContext existir,
 * então não pode ser um @Component comum.
 *
 * Silencioso se o arquivo não existir (cada máquina decide se usa .env ou
 * variáveis de ambiente reais). Adicionado com prioridade baixa (addLast) de
 * propósito: se a mesma chave já existir como variável de ambiente real do
 * sistema operacional, essa continua vencendo - o .env é só um atalho local.
 */
public class DotenvEnvironmentPostProcessor implements EnvironmentPostProcessor {

    private static final String ARQUIVO = ".env";

    @Override
    public void postProcessEnvironment(ConfigurableEnvironment environment, SpringApplication application) {
        Path caminho = Path.of(ARQUIVO);
        if (!Files.isRegularFile(caminho)) {
            return;
        }

        Map<String, Object> valores = new LinkedHashMap<>();
        try {
            for (String linha : Files.readAllLines(caminho, StandardCharsets.UTF_8)) {
                String linhaLimpa = linha.strip();
                if (linhaLimpa.isEmpty() || linhaLimpa.startsWith("#")) {
                    continue;
                }

                int separador = linhaLimpa.indexOf('=');
                if (separador <= 0) {
                    continue;
                }

                String chave = linhaLimpa.substring(0, separador).strip();
                String valor = linhaLimpa.substring(separador + 1).strip();
                boolean entreAspas = valor.length() >= 2
                        && ((valor.startsWith("\"") && valor.endsWith("\"")) || (valor.startsWith("'") && valor.endsWith("'")));
                if (entreAspas) {
                    valor = valor.substring(1, valor.length() - 1);
                }

                valores.put(chave, valor);
            }
        } catch (IOException ex) {
            throw new IllegalStateException("Falha ao ler o arquivo " + ARQUIVO, ex);
        }

        if (!valores.isEmpty()) {
            environment.getPropertySources().addLast(new MapPropertySource("dotenv", valores));
        }
    }
}
