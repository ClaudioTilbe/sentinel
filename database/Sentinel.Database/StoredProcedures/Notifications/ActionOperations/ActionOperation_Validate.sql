CREATE PROCEDURE [notifications].[ActionOperation_Validate]
    @MediaTypeId BIGINT,
    @MessageTemplate NVARCHAR(MAX),
    @UserId BIGINT = NULL,
    @Destination NVARCHAR(512) = NULL,
    @ExecutionOrder INT = 1,
    @DelaySeconds INT = 0,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    ------------------------------------------------------------
    -- Validate message template.
    ------------------------------------------------------------

    IF @MessageTemplate IS NULL
        OR LEN(TRIM(@MessageTemplate)) = 0
        THROW 58037, 'Message template is required.', 1;

    ------------------------------------------------------------
    -- Validate execution order.
    ------------------------------------------------------------

    IF @ExecutionOrder IS NULL OR @ExecutionOrder <= 0
        THROW 58038, 'Invalid operation execution order.', 1;

    ------------------------------------------------------------
    -- Validate execution delay.
    ------------------------------------------------------------

    IF @DelaySeconds IS NULL OR @DelaySeconds < 0
        THROW 58039, 'Invalid operation delay.', 1;

    ------------------------------------------------------------
    -- Validate enabled flag.
    ------------------------------------------------------------

    IF @IsEnabled IS NULL
        THROW 58040, 'Operation enabled flag is required.', 1;

    ------------------------------------------------------------
    -- Validate destination configuration.
    ------------------------------------------------------------

    IF NOT
    (
        (
            @UserId IS NOT NULL
            AND @Destination IS NULL
        )
        OR
        (
            @UserId IS NULL
            AND @Destination IS NOT NULL
            AND LEN(TRIM(@Destination)) > 0
        )
    )
        THROW 58041, 'Invalid operation destination configuration.', 1;

    ------------------------------------------------------------
    -- Validate media type.
    ------------------------------------------------------------

    IF NOT EXISTS
    (
        SELECT 1

        FROM [notifications].[MediaTypes] WITH (HOLDLOCK)

        WHERE [Id] = @MediaTypeId
    )
        THROW 58042, 'Operation media type does not exist.', 1;

    ------------------------------------------------------------
    -- Validate user.
    ------------------------------------------------------------

    IF @UserId IS NOT NULL
        AND NOT EXISTS
        (
            SELECT 1

            FROM [security].[Users] WITH (HOLDLOCK)

            WHERE [Id] = @UserId
        )
        THROW 58043, 'Operation recipient user does not exist.', 1;
END;
GO