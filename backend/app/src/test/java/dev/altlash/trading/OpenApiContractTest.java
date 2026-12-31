package dev.altlash.trading;

import static org.assertj.core.api.Assertions.assertThat;

import com.atlassian.oai.validator.OpenApiInteractionValidator;
import com.atlassian.oai.validator.model.SimpleRequest;
import com.atlassian.oai.validator.model.SimpleResponse;
import com.atlassian.oai.validator.report.ValidationReport;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.context.annotation.Import;

/** The running API must match contracts/openapi.yaml, the source of truth. */
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
class OpenApiContractTest {

  @Value("${local.server.port}")
  int port;

  @Test
  void healthResponseMatchesContract() throws Exception {
    var http = HttpClient.newHttpClient();
    HttpResponse<String> response =
        http.send(
            HttpRequest.newBuilder(URI.create("http://localhost:" + port + "/api/health")).build(),
            HttpResponse.BodyHandlers.ofString());

    var validator =
        OpenApiInteractionValidator.createFor(System.getProperty("openapi.spec")).build();
    ValidationReport report =
        validator.validate(
            SimpleRequest.Builder.get("/api/health").build(),
            SimpleResponse.Builder.status(response.statusCode())
                .withContentType("application/json")
                .withBody(response.body())
                .build());

    assertThat(report.getMessages()).isEmpty();
  }
}
