package dev.altlash.trading;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.jdbc.core.JdbcTemplate;

@SpringBootTest
@Import(TestcontainersConfiguration.class)
class PostgresIntegrationTest {

  @Autowired JdbcTemplate jdbc;

  @Test
  void databaseAnswersAndFlywayRan() {
    assertThat(jdbc.queryForObject("select 1", Integer.class)).isEqualTo(1);
    assertThat(jdbc.queryForObject("select count(*) from flyway_schema_history", Integer.class))
        .isEqualTo(1);
  }
}
