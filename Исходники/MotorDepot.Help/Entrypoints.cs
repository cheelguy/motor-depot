namespace MotorDepot.Help;

public static class Entrypoints
{
    public static Control ShowContents(ItemAccess item)
    {
        var topics = new (string Name, string Text)[]
        {
            ("Вход и меню", "Укажите логин и пароль и нажмите «Войти». Меню зависит от полномочий сотрудника. Раздел «Выход» завершает сеанс и возвращает окно входа."),
            ("Справочники и операции", "Выберите раздел и нужную команду. Наберите часть значения в поле поиска. Нажмите заголовок столбца для сортировки, повторите нажатие для обратного порядка. F5 перечитывает данные."),
            ("Карточка записи", "«Добавить» открывает новую карточку. «Изменить» или двойной щелчок открывает выбранную запись. Заполните поля со звёздочкой. Связанные значения выбирайте из списков. Для записи данных нажмите «Сохранить». Даты не могут быть позже сегодняшнего дня. Если значение не подходит по формату, например ФИО с цифрами или номер дома со знаками, программа сообщит правило заполнения поля. «Удалить» требует подтверждения."),
            ("Документы", "Выберите документ. Запросы по заданию находятся в подменю «Запросы по заданию». Над таблицей задайте параметры: период, автомашину, категорию, марку, бригадира или специалиста. Значение «(все)» отключает отбор по параметру. «Выполнить» или F5 формирует документ по заданным параметрам. Поле поиска и сортировка определяют, какие строки попадут в XLSX и в каком порядке. В окне сохранения укажите имя и папку книги."),
            ("Клавиатура", "Alt открывает доступ к меню. Стрелки меняют выбранную строку. Ctrl+F переводит курсор в поиск. Ctrl+N открывает добавление, F2 — карточку, Delete — подтверждение удаления. Доступность команд зависит от полномочий."),
            ("Пароль и настройки", "В меню «Разное» можно изменить размер текста и пароль. Для смены пароля введите текущий пароль и дважды новый. Новый пароль должен содержать не менее восьми символов. Администратору доступен пункт «Права пользователей»: выберите пользователя, отметьте для каждой команды чтение, добавление, изменение и удаление и нажмите «Сохранить». Без чтения остальные права не выдаются.")
        };

        var layout = Page(item.Title, "Руководство пользователя");
        var split = new SplitContainer
        {
            Dock = DockStyle.Fill, SplitterDistance = 240, FixedPanel = FixedPanel.Panel1,
            Size = new Size(860, 430)
        };
        var list = new ListBox { Dock = DockStyle.Fill, IntegralHeight = false };
        var text = new TextBox
        {
            Dock = DockStyle.Fill, Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Vertical, BackColor = Color.White
        };
        list.Items.AddRange(topics.Select(topic => topic.Name).ToArray());
        list.SelectedIndexChanged += (_, _) => text.Text = list.SelectedIndex >= 0 ? topics[list.SelectedIndex].Text : "";
        split.Panel1.Controls.Add(list);
        split.Panel2.Controls.Add(text);
        list.SelectedIndex = 0;
        layout.Controls.Add(split, 0, 2);
        return layout;
    }

    public static Control ShowAbout(ItemAccess item)
    {
        var layout = Page("Автопредприятие", "Информационная система пассажирских и грузовых перевозок");
        var text = Ui.Label("НГТУ, кафедра автоматизированных систем управления\nШиринов Д. А., группа АП-426\n\nC# · Windows Forms · SQLite");
        layout.Controls.Add(text, 0, 2);
        return layout;
    }

    private static TableLayoutPanel Page(string title, string detail)
    {
        var layout = Ui.Stack(3);
        layout.Padding = new Padding(25, 20, 25, 14);
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        Ui.Header(layout, title, detail);
        return layout;
    }
}
