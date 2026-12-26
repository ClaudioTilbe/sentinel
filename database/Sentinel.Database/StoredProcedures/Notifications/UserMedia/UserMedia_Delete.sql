CREATE PROCEDURE [notifications].[UserMedia_Delete]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY

        DELETE FROM [notifications].[UserMedia]

        WHERE [Id] = @Id;

        IF @@ROWCOUNT = 0
            THROW 58018, 'User media does not exist.', 1;

        SELECT @Id AS [Id];

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() = 547
            THROW 58019, 'User media has existing dependencies.', 1;

        THROW;

    END CATCH;
END;
GO