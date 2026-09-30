package com.nossa_lista.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * Serve os arquivos enviados pelos usuários (hoje só avatares) diretamente do
 * disco, em vez de guardar bytes no banco - consistente com o resto do app,
 * que já trata toda imagem (capa de mídia) como uma URL simples.
 */
@Configuration
public class UploadConfig implements WebMvcConfigurer {

    @Value("${app.upload.dir}")
    private String uploadDir;

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        registry.addResourceHandler("/uploads/**")
                .addResourceLocations("file:" + uploadDir + "/");
    }
}
