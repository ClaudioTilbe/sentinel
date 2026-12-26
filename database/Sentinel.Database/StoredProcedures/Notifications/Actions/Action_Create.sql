CREATE PROCEDURE [notifications].[Action_Create]
    @Name NVARCHAR(128),
    @EventType INT,
    @Description NVARCHAR(1024) = NULL,
    @EvaluationMode INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL
        THROW 58020, 'Action name is required.', 1;

    IF @EventType IS NULL
        OR @EventType NOT IN (1, 2)
        THROW 58021, 'Invalid action event type.', 1;

    IF @EvaluationMode IS NULL
        OR @EvaluationMode NOT IN (1, 2)
        THROW 58022, 'Invalid action evaluation mode.', 1;

    DECLARE @Id BIGINT;

    BEGIN TRY

        INSERT INTO [notifications].[Actions]
        (
            [Name],
            [Description],
            [EventType],
            [EvaluationMode],
            [IsEnabled]
        )
        VALUES
        (
            @Name,
            @Description,
            @EventType,
            @EvaluationMode,
            0
        );

        SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

        SELECT @Id AS [Id];

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 58023, 'Action name already exists.', 1;

        THROW;

    END CATCH;
END;
GO