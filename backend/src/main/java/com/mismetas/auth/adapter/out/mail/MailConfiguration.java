package com.mismetas.auth.adapter.out.mail;

import com.mismetas.auth.application.port.out.MailPort;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
@EnableConfigurationProperties(MailProperties.class)
class MailConfiguration {

  @Bean
  MailPort mail(MailProperties properties) {
    return switch (properties.provider()) {
      case OFF -> new NoMail();
      case SMTP -> new SmtpMail(properties);
    };
  }
}
