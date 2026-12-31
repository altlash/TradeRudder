package dev.altlash.trading;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class HealthControllerTest {

  @Test
  void reportsUp() {
    assertThat(new HealthController().health().status()).isEqualTo("UP");
  }
}
