package dev.altlash.trading.acceptance;

import static org.assertj.core.api.Assertions.assertThat;

import io.cucumber.java.en.Given;
import io.cucumber.java.en.Then;
import io.cucumber.java.en.When;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import org.springframework.beans.factory.annotation.Value;

public class HealthSteps {

  @Value("${local.server.port}")
  int port;

  private HttpResponse<String> response;

  @Given("the service is running")
  public void theServiceIsRunning() {
    assertThat(port).isPositive();
  }

  @When("I ask for the health status")
  public void iAskForTheHealthStatus() throws Exception {
    response =
        HttpClient.newHttpClient()
            .send(
                HttpRequest.newBuilder(URI.create("http://localhost:" + port + "/api/health"))
                    .build(),
                HttpResponse.BodyHandlers.ofString());
  }

  @Then("the response says the service is up")
  public void theResponseSaysTheServiceIsUp() {
    assertThat(response.statusCode()).isEqualTo(200);
    assertThat(response.body()).contains("\"status\":\"UP\"");
  }
}
