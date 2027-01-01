package com.mismetas.journal;

import com.mismetas.journal.application.port.out.JournalRepositoryPort;
import com.mismetas.journal.application.service.JournalService;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class JournalConfiguration {

  @Bean
  JournalService journalService(JournalRepositoryPort journal, SyncLogPort log, ClockPort clock) {
    return new JournalService(journal, log, clock);
  }
}
