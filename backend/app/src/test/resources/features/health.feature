Feature: Service health

  Scenario: The service reports that it is up
    Given the service is running
    When I ask for the health status
    Then the response says the service is up
