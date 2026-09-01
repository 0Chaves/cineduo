package com.nossa_lista.security;

import de.mkammerer.argon2.Argon2;
import de.mkammerer.argon2.Argon2Factory;
import org.springframework.security.crypto.password.PasswordEncoder;

/**
 * Não é @Component de propósito: é instanciada uma única vez dentro do @Bean
 * passwordEncoder() em WebSecurityConfig. Registrar como @Component E como @Bean
 * ao mesmo tempo criaria duas definições de bean do tipo PasswordEncoder, o que
 * faz o Spring Security não conseguir escolher qual usar e cair silenciosamente
 * no DelegatingPasswordEncoder padrão (que não entende o formato do hash Argon2).
 */
public class Argon2idPasswordEncoder implements PasswordEncoder {

    private static final int ITERATIONS = 3;
    private static final int MEMORY = 65536; // 64 MB
    private static final int PARALLELISM = 4;

    // Cria a instância do Argon2id
    private static final Argon2 argon2 = Argon2Factory.create(Argon2Factory.Argon2Types.ARGON2id);

    @Override
    public String encode(CharSequence rawPassword) {
        if (rawPassword == null) {
            throw new IllegalArgumentException("A senha não pode ser nula");
        }

        // Conversão segura para limpar a memória depois
        char[] passwordArray = rawPassword.toString().toCharArray();
        try {
            return argon2.hash(ITERATIONS, MEMORY, PARALLELISM, passwordArray);
        } finally {
            argon2.wipeArray(passwordArray);
        }
    }

    @Override
    public boolean matches(CharSequence rawPassword, String encodedPassword) {
        if (encodedPassword == null || rawPassword == null) {
            return false;
        }

        char[] passwordArray = rawPassword.toString().toCharArray();
        try {
            return argon2.verify(encodedPassword, passwordArray);
        } finally {
            argon2.wipeArray(passwordArray);
        }
    }
}
