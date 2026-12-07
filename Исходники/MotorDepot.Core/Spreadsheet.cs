using System.Globalization;
using System.IO.Compression;
using System.Xml;

namespace MotorDepot;

public static class Spreadsheet
{
    private const string SheetNs = "http://schemas.openxmlformats.org/spreadsheetml/2006/main";

    public static void Save(string fileName, DataSnapshot snapshot)
    {
        var target = Path.GetFullPath(fileName);
        var temporary = Path.Combine(Path.GetDirectoryName(target)!, $".depot-{Guid.NewGuid():N}.tmp");
        try
        {
            using (var stream = File.Create(temporary))
                Write(stream, snapshot);
            File.Move(temporary, target, overwrite: true);
        }
        finally
        {
            File.Delete(temporary);
        }
    }

    public static void Write(Stream stream, DataSnapshot snapshot)
    {
        using var zip = new ZipArchive(stream, ZipArchiveMode.Create, leaveOpen: true);
        Add(zip, "[Content_Types].xml", """
            <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
              <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
              <Default Extension="xml" ContentType="application/xml"/>
              <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
              <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
            </Types>
            """);
        Add(zip, "_rels/.rels", """
            <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
              <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
            </Relationships>
            """);
        Add(zip, "xl/workbook.xml", """
            <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"
                xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
              <sheets><sheet name="Документ" sheetId="1" r:id="rId1"/></sheets>
            </workbook>
            """);
        Add(zip, "xl/_rels/workbook.xml.rels", """
            <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
              <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
            </Relationships>
            """);
        using var sheet = zip.CreateEntry("xl/worksheets/sheet1.xml").Open();
        using var xml = XmlWriter.Create(sheet);
        xml.WriteStartElement("worksheet", SheetNs);
        xml.WriteStartElement("cols", SheetNs);
        for (var i = 0; i < snapshot.Columns.Count; i++)
        {
            var width = Math.Clamp(Math.Max(snapshot.Columns[i].Name.Length,
                snapshot.Rows.Select(row => row[i]?.ToString()?.Length ?? 0).DefaultIfEmpty().Max()) + 3, 12, 56);
            xml.WriteStartElement("col", SheetNs);
            xml.WriteAttributeString("min", (i + 1).ToString(CultureInfo.InvariantCulture));
            xml.WriteAttributeString("max", (i + 1).ToString(CultureInfo.InvariantCulture));
            xml.WriteAttributeString("width", width.ToString(CultureInfo.InvariantCulture));
            xml.WriteAttributeString("customWidth", "1");
            xml.WriteEndElement();
        }
        xml.WriteEndElement();
        xml.WriteStartElement("sheetData", SheetNs);
        WriteRow(xml, snapshot.Columns.Select(column => column.Name));
        foreach (var row in snapshot.Rows)
            WriteRow(xml, row);
        xml.WriteEndElement();
        xml.WriteEndElement();
    }

    private static void Add(ZipArchive zip, string path, string xml)
    {
        using var writer = new StreamWriter(zip.CreateEntry(path).Open());
        writer.Write(xml);
    }

    private static void WriteRow(XmlWriter xml, IEnumerable<object?> row)
    {
        xml.WriteStartElement("row", SheetNs);
        foreach (var value in row)
        {
            xml.WriteStartElement("c", SheetNs);
            if (value is long or double)
                xml.WriteElementString("v", SheetNs, Convert.ToString(value, CultureInfo.InvariantCulture));
            else if (value is not null)
            {
                xml.WriteAttributeString("t", "inlineStr");
                xml.WriteStartElement("is", SheetNs);
                xml.WriteStartElement("t", SheetNs);
                xml.WriteAttributeString("xml", "space", null, "preserve");
                xml.WriteString(value.ToString());
                xml.WriteEndElement();
                xml.WriteEndElement();
            }
            xml.WriteEndElement();
        }
        xml.WriteEndElement();
    }
}
