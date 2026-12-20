CREATE PROCEDURE [events].[Problem_Acknowledge]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Id IS NULL
        THROW 53012, 'Problem identifier is required.', 1;

    DECLARE @ExistingProblemId BIGINT;
    DECLARE @IsAcknowledged BIT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT
            @ExistingProblemId = [Id],
            @IsAcknowledged = [IsAcknowledged]
        FROM [events].[Problems]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @Id;

        IF @ExistingProblemId IS NULL
            THROW 53013, 'Problem does not exist.', 1;

        IF @IsAcknowledged = 1
        BEGIN
            COMMIT TRANSACTION;

            SELECT
                @Id AS [ProblemId],
                CAST(1 AS BIT) AS [IsAcknowledged],
                CAST(0 AS BIT) AS [Changed];

            RETURN;
        END;

        UPDATE [events].[Problems]
        SET [IsAcknowledged] = 1
        WHERE [Id] = @Id;

        COMMIT TRANSACTION;

        SELECT
            @Id AS [ProblemId],
            CAST(1 AS BIT) AS [IsAcknowledged],
            CAST(1 AS BIT) AS [Changed];

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO