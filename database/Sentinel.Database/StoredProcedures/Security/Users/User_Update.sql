CREATE PROCEDURE [security].[User_Update]
    @Id BIGINT,
    @Username NVARCHAR(128),
    @Email NVARCHAR(254),
    @DisplayName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Username = NULLIF(TRIM(@Username), N'');
    SET @Email = NULLIF(TRIM(@Email), N'');
    SET @DisplayName = NULLIF(TRIM(@DisplayName), N'');

    IF @Username IS NULL
        THROW 54001, 'Username is required.', 1;

    IF @Email IS NULL
        THROW 54002, 'Email is required.', 1;

    IF @DisplayName IS NULL
        THROW 54003, 'Display name is required.', 1;

    BEGIN TRY

        UPDATE [security].[Users]
        SET
            [Username] = @Username,
            [Email] = @Email,
            [DisplayName] = @DisplayName,
            [UpdatedAtUtc] = SYSUTCDATETIME()
        WHERE [Id] = @Id;

        IF @@ROWCOUNT = 0
            THROW 54009, 'User does not exist.', 1;

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 54006, 'Username or email already exists.', 1;

        THROW;

    END CATCH;
END;
GO