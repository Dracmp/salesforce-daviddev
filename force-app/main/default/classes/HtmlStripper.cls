public class HtmlStripper {
    @InvocableMethod(label='Rich Text to Plain Text')
    public static List<String> stripHtmlTags(List<String> richTextList) {
        List<String> plainTextList = new List<String>();
        for (String richText : richTextList) {
            if (richText == null) {
                plainTextList.add('');
            } else {
                // Cambiamos <br> o <br/> por un salto de línea
                String plainText = richText.replaceAll('<br\\s*/?>', '\n\n');
                // Reemplazamos &nbsp; con espacios
                plainText = plainText.replaceAll('&nbsp;', ' ');
                // Reemplazamos tags <ol>, <ul>, <li> con line breaks y guiones o asteriscos para mantener la estructura de la lista
                plainText = plainText.replaceAll('<ol>', '\n\n');
                plainText = plainText.replaceAll('</ol>', '');
                plainText = plainText.replaceAll('<ul>', '\n\n');
                plainText = plainText.replaceAll('</ul>', '');
                plainText = plainText.replaceAll('<li>', '- '); // Guiones para listas ordenadas
                plainText = plainText.replaceAll('</li>', '\n');
                // Eliminamos las demás tags html
                plainText = plainText.replaceAll('<.*?>', '');
                plainTextList.add(plainText);
            }
        }
        return plainTextList;
    }
}