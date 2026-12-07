namespace MotorDepot;

internal sealed class LoginForm : Form
{
    public Session? Session { get; private set; }

    public LoginForm(Database database)
    {
        Text = "Автопредприятие — вход";
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        AutoScaleMode = AutoScaleMode.Dpi;
        MinimizeBox = false;
        MaximizeBox = false;
        ClientSize = new Size(480, 384);
        BackColor = Ui.Paper;
        ForeColor = Ui.Ink;
        Font = new Font("Segoe UI", Preferences.FontSize);

        var page = Ui.Stack(8);
        page.Padding = new Padding(30, 24, 30, 18);
        for (var i = 0; i < 8; i++)
            page.RowStyles.Add(new RowStyle(i == 7 ? SizeType.Percent : SizeType.AutoSize, i == 7 ? 100 : 0));
        Ui.Header(page, "Автопредприятие", "Вход в информационную систему");
        var login = new TextBox { AccessibleName = "Логин", Dock = DockStyle.Fill, MaxLength = 100 };
        var password = new TextBox { AccessibleName = "Пароль", Dock = DockStyle.Fill, MaxLength = 256, UseSystemPasswordChar = true };
        login.Margin = new Padding(0, 3, 0, 14);
        password.Margin = new Padding(0, 3, 0, 13);
        page.Controls.Add(Ui.Label("Логин"), 0, 2);
        page.Controls.Add(login, 0, 3);
        page.Controls.Add(Ui.Label("Пароль"), 0, 4);
        page.Controls.Add(password, 0, 5);
        var actions = Ui.Toolbar();
        var enter = Ui.Button("&Войти", true);
        var cancel = Ui.Button("Закрыть");
        cancel.DialogResult = DialogResult.Cancel;
        actions.Controls.AddRange([enter, cancel]);
        page.Controls.Add(actions, 0, 6);
        var status = Ui.Label("");
        status.ForeColor = Color.FromArgb(155, 37, 45);
        page.Controls.Add(status, 0, 7);
        Controls.Add(page);
        AcceptButton = enter;
        CancelButton = cancel;
        ActiveControl = login;
        enter.Click += (_, _) => Ui.Try(this, () =>
        {
            if (string.IsNullOrWhiteSpace(login.Text) || password.Text.Length == 0)
            {
                status.Text = "Введите логин и пароль.";
                return;
            }
            Session = database.Authenticate(login.Text, password.Text);
            password.Clear();
            if (Session is null)
            {
                status.Text = "Неверный логин или пароль.";
                password.Focus();
                return;
            }
            DialogResult = DialogResult.OK;
        });
    }
}
