/**
 * Handles interactivity requests from Slack.
 * This class is designed to provide a valid endpoint for Slack's interactive features.
 *
 * @see https://api.slack.com/interactivity
 */
@RestResource(urlMapping='/slack/interactivity/*')
global with sharing class SlackInteractivityHandler {
  /**
   * Handles incoming interaction requests from Slack.
   * This method processes the payload sent by Slack and returns a 200 OK response by default.
   * You can extend this method to include logic for handling specific actions such as button clicks.
   *
   * @throws Exception If there is an error processing the request.
   * @example
   * {@code
   * SlackInteractivityHandler.handleInteraction();
   * }
   */
  @HttpPost
  global static void handleInteraction() {
    // This method simply exists to provide a valid endpoint.
    // Slack will send a payload, and this method will return a 200 OK by default.
    // You can add logic here later if you need to handle button clicks or other actions.
    RestContext.response.statusCode = 200;
    System.debug('Received Slack interactivity request.');
  }
}