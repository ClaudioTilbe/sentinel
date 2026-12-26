CREATE PROCEDURE [notifications].[UserMedia_Disable]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @IsEnabled BIT;
    DECLARE @Changed BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT @IsEnabled = [IsEnabled]

        FROM [notifications].[UserMedia]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @IsEnabled IS NULL
            THROW 58018, 'User media does not exist.', 1;

        IF @IsEnabled = 1
        BEGIN

            UPDATE [notifications].[UserMedia]

            SET [IsEnabled] = 0

            WHERE [Id] = @Id;

            SET @Changed = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            CAST(0 AS BIT) AS [IsEnabled],
            @Changed AS [Changed];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO