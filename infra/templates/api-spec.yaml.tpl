# api-spec.yaml.tpl

swagger: '2.0'
info:
  title: Visitor Counter API
  description: API for the Cloud Resume Challenge visitor counter.
  version: 1.0.0
schemes:
  - https
produces:
  - application/json
paths:
  /count: # I suggest using a more descriptive path like /count instead of /
    get:
      summary: "Increments and returns the visitor count."
      operationId: visitorCounter
      x-google-backend:
        address: ${function_url} # This is the variable Terraform will insert
      responses:
        '200':
          description: A successful response with the visitor count.
          schema:
            type: object